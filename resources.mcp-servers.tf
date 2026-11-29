# -----------
# MCP SERVERS
# -----------
# MCP servers are API resources of type "mcp" and are not supported by the azurerm provider, so they are created with the azapi provider.
# An MCP server is defined in the same folder structure as APIs (artifacts/apis/<name>/apiInformation.json), with "properties.type" set to "mcp".
#
# Two patterns are supported:
# 1. Expose REST API operations as MCP tools. Each tool is defined in artifacts/apis/<name>/tools/<tool name>/toolInformation.json.
# 2. Passthrough to an existing MCP server, by setting "properties.serviceUrl" (or "properties.backendId") and "properties.mcpProperties".
locals {
  mcp_api_version = "2025-09-01-preview"

  # Name of the files holding the tool information and policy
  mcp_tool_information_file = var.mcp_tool_information_filename
  mcp_policy_file           = var.api_policy_filename
  mcp_policy_fallback_file  = "policy.xml"

  # Decoded information file for each API directory that is an MCP server
  mcp_servers = {
    for directory in local.apis : directory => jsondecode(file("${local.apis_path}/${directory}/${local.api_information_file}")) if
    fileexists("${local.apis_path}/${directory}/${local.api_information_file}") &&
    try(jsondecode(file("${local.apis_path}/${directory}/${local.api_information_file}")).properties.type, "") == "mcp"
  }

  # Decoded information file for each MCP tool. Key is "<mcp server directory>/<tool name>".
  mcp_tools = {
    for file in fileset(local.apis_path, "*/tools/*/${local.mcp_tool_information_file}") :
    "${split("/", file)[0]}/${split("/", file)[2]}" => jsondecode(file("${local.apis_path}/${file}")) if
    contains(keys(local.mcp_servers), split("/", file)[0])
  }

  # Product bindings. Key is "<product directory>/<mcp server directory>".
  mcp_product_bindings = toset(flatten([
    for directory in local.products : [
      for api in jsondecode(file("${local.products_path}/${directory}/${local.product_information_file}")).properties.apis :
      "${directory}/${api}" if contains(keys(local.mcp_servers), api)
    ] if
    fileexists("${local.products_path}/${directory}/${local.product_information_file}") &&
    can(jsondecode(file("${local.products_path}/${directory}/${local.product_information_file}")).properties.apis)
  ]))
}

# Create MCP server
resource "azapi_resource" "mcp_server" {
  for_each = local.mcp_servers

  type      = "Microsoft.ApiManagement/service/apis@${local.mcp_api_version}"
  name      = lower(replace(each.key, " ", "-"))
  parent_id = data.azurerm_api_management.main.id

  # Preview API versions may not be part of the provider's embedded schema
  schema_validation_enabled = false

  # Properties that are not set in the information file are left out
  body = {
    properties = {
      for key, value in {
        displayName          = each.value.properties.displayName
        description          = try(each.value.properties.description, null)
        path                 = try(each.value.properties.path, null)
        type                 = "mcp"
        protocols            = try(each.value.properties.protocols, ["https"])
        serviceUrl           = try(each.value.properties.serviceUrl, null)
        backendId            = try(each.value.properties.backendId, null)
        subscriptionRequired = try(each.value.properties.subscriptionRequired, null)
        mcpProperties        = try(each.value.properties.mcpProperties, null)
      } : key => value if value != null
    }
  }

  lifecycle {
    # Same rule as for regular APIs, see var.allow_api_without_path
    postcondition {
      condition     = var.allow_api_without_path || try(each.value.properties.path, "") != ""
      error_message = "MCP server without path is not allowed. Set 'allow_api_without_path' to 'true' to allow this."
    }
  }
}

# Create MCP tool (maps an existing REST API operation in APIM to an MCP tool)
resource "azapi_resource" "mcp_tool" {
  for_each = local.mcp_tools

  type      = "Microsoft.ApiManagement/service/apis/tools@${local.mcp_api_version}"
  name      = split("/", each.key)[1]
  parent_id = azapi_resource.mcp_server[split("/", each.key)[0]].id

  schema_validation_enabled = false

  body = {
    properties = {
      for key, value in {
        displayName = try(each.value.properties.displayName, split("/", each.key)[1])
        description = try(each.value.properties.description, null)
        # Either a full resource ID, or "<api name>/<operation name>" which is resolved to the operation in this API Management instance.
        operationId = startswith(each.value.properties.operationId, "/") ? each.value.properties.operationId : "${data.azurerm_api_management.main.id}/apis/${split("/", each.value.properties.operationId)[0]}/operations/${split("/", each.value.properties.operationId)[1]}"
      } : key => value if value != null
    }
  }

  # The operations the tools point at are created by the APIs
  depends_on = [azurerm_api_management_api.main]
}

# Create MCP server policy
resource "azapi_resource" "mcp_server_policy" {
  # Only create if policy file exists
  for_each = toset([
    for directory in keys(local.mcp_servers) : directory if
    fileexists("${local.apis_path}/${directory}/${local.mcp_policy_file}") ||
    (
      var.api_policy_fallback_to_default_filename &&
      fileexists("${local.apis_path}/${directory}/${local.mcp_policy_fallback_file}")
    )
  ])

  type      = "Microsoft.ApiManagement/service/apis/policies@${local.mcp_api_version}"
  name      = "policy"
  parent_id = azapi_resource.mcp_server[each.key].id

  schema_validation_enabled = false

  body = {
    properties = {
      format = "rawxml"
      # Using the value configured in var.api_policy_filename if it exists. If the file doesn't exist, it looks for the fallback file (policy.xml).
      value = try(file("${local.apis_path}/${each.key}/${local.mcp_policy_file}"), file("${local.apis_path}/${each.key}/${local.mcp_policy_fallback_file}"))
    }
  }

  # The policy may reference backends (set-backend-service) and named values, and API Management validates these when the policy is saved
  depends_on = [
    azurerm_api_management_backend.main,
    azurerm_api_management_named_value.main
  ]
}

# Add MCP server(s) to product
resource "azapi_resource" "mcp_server_product" {
  for_each = local.mcp_product_bindings

  type = "Microsoft.ApiManagement/service/products/apis@${local.mcp_api_version}"
  # Using regex to extract the MCP server name. The name is at the end of the string after the slash ("/")
  name = azapi_resource.mcp_server[regex("[^/]+$", each.key)].name
  # Using regex to extract key product ID. The product ID is at the start of the string before the slash ("/")
  parent_id = azurerm_api_management_product.main[regex("[^/]+", each.key)].id

  schema_validation_enabled = false

  body = {}
}
