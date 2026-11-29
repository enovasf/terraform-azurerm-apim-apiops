# APIs
This folder contains the APIs.

Each subfolder represents each API. The subfolders should contain the following files:
* `apiInformation.json`: Information about the API _(required)_.
* `specification.json` or `specification.yaml`: OpenAPI specification _(required)_.
* `policy.xml`: API policy file _(optional)_.
## MCP servers
An API folder can also define an MCP server, by setting `"type": "mcp"` in `apiInformation.json`. MCP servers do not have a specification file. Instead they use one of these patterns:
* Expose REST API operations as MCP tools: add one subfolder per tool under `tools/<tool name>/`, each with a `toolInformation.json` _(see `conference-mcp`)_. `operationId` is either `<api name>/<operation name>` or a full resource ID of an APIM operation.
* Passthrough to an existing MCP server: set `serviceUrl` (or `backendId`) and `mcpProperties` in `apiInformation.json`.

`policy.xml` is optional. MCP servers can be added to products in the same way as APIs. Avoid `context.Response.Body` in MCP server policies, as it breaks streaming.
