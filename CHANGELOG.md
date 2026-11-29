# Changelog

## v1.4.1 - 2026-11-29
* Fix MCP server policy being created before the backends and named values it references.

## v1.4.0 - 2026-11-29
* Add support for Azure API Management MCP servers (`type: "mcp"` in `apiInformation.json`), including tools, policy and product binding. Uses the `azapi` provider, which is now a required provider (`>= 2.14`).
* Add `mcp_tool_information_filename` variable and `mcp_servers` and `mcp_tools` outputs.

## v1.3.0 - 2026-11-29
* Update minimum versions to latest minor: Terraform `>= 1.17.0`, `azurerm` `>= 5.15` and `azuread` `>= 3.10`.

## v1.2.4 - 2026-01-20
* Simplify exported outputs to improve structure and clarity.

## v1.2.3 - 2026-01-19
* Fix `for_each` fallback to use `toset([])` for certificates and groups.

## v1.2.2 - 2026-01-16
* Add outputs for the resources created.

## v1.2.1 - 2024-04-30
* Make description field in APIs and Products optional.
* Fix logic error in product policy resource introduced in v1.2.0.
* Using `try()` instead of conditional `can()` in arguments.

## v1.2.0 - 2024-04-26
* Added option to fallback to default policy filename (`policy.xml`), if custom policy filename doesn't exist. This can be useful if custom policy filename is used to differentiate between runtime environments, but in some APIs or products the policy should be the same in all runtime environments. In this case, you then only need to configure one `policy.xml`.

## v1.1.0 - 2024-03-25
* Add support for configuring custom filenames in the artifacts folder. This can, for example, be used to differentiate between runtime environments.

## v1.0.0 - 2023-05-23
* Initial version