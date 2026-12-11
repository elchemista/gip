# MCP adapter and A2A design

An A2A adapter can advertise a manifest reference through its Agent Card and maintain a table linking tasks to GIP request keys. Carry signed request bytes in a data part. Bind each verified observation to its task before projecting an A2A status. Keep the GIP sequence, digest and detailed status so that a coarse task status never collapses receipt into execution. A task spanning multiple domains needs a separate mapping for each governed request. [A2A specification](https://a2a-protocol.org/latest/specification/)

## Signed A2A message exchange

The optional GIP extension at `https://github.com/elchemista/gip/tree/main/profiles/a2a` uses A2A 1.0 JSON-RPC `SendMessage` to carry original packed detached bytes. A request has a single data part with media type `application/vnd.gip.detached+json`. Its data object contains `packet`, which is Base64 of the original packed bytes. The receiver MUST bind the transport-authenticated actor to the signed GIP sender and dispatch the packet under the native GIP gateway rules. [A2A JSON-RPC binding](https://a2a-protocol.org/v1.0.1/specification/#9-json-rpc-protocol-binding)

A successful response carries `result.message` with role `ROLE_AGENT` and a data part of the same media type. Its data is `{ "accepted": true }` for intake or `{ "packet": "…" }` for a retrieved signed observation. The `contextId` is `gip-` followed by the lowercase hexadecimal SHA-256 digest of the UTF-8 JSON array `[sender, recipient, request_id]` encoded without optional whitespace. Sender and recipient are the GIP caller and recipient identities and `request_id` is the original GIP request ID. The caller correlates and verifies signed observations under the core binding.

The request can omit `contextId` or supply the ID derived for that interaction. This profile rejects unrelated context IDs and task IDs. A deployment that projects GIP lifecycle into A2A Tasks supplies the mapping and separate task authorization.

The adapter exposes GIP failure codes as JSON-RPC `-32000` errors. `error.data` is an array containing a `google.rpc.ErrorInfo` object with `@type` equal to `type.googleapis.com/google.rpc.ErrorInfo`, domain `gip`, uppercase public code in `reason` and lowercase public code in `metadata.code`. [ExGIP A2A adapter](../../../ex_gip/lib/ex_gip/a2a.ex)

## MCP stdio

ExGIP's MCP stdio adapter exposes scoped submission and status tools with JSON Schema inputs. The host fixes the GIP sender, recipient, capability, relationship and purpose in its configuration. Tool arguments provide application input and an idempotency key. A status tool reads verified caller observations and can disclose a projection selected by host policy. See the [MCP guide](../../../ex_gip/guides/mcp.md) for the stdio server and SDK client. The caller's local policy governs use of the tool and disclosure to the target. An asynchronous invocation may return an interaction reference that supports later observation retrieval. Verify the signed final output before making it available as a completed tool result. Treat tool descriptions and returned text as application data. [MCP specification](https://modelcontextprotocol.io/specification)
