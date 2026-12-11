# Bindings and adapters

| Profile | Status and purpose |
| --- | --- |
| [Governed Service Interface](service/README.md) | Optional Service Card for discovery and governed REST and MCP interfaces. |
| [Detached Ed25519](detached.md) | Implemented. Preserves exact bytes and authenticates requests, outcome retrievals and outcomes. |
| [HTTP, OpenAPI and WebSocket](openapi/README.md) | Implemented. Publishes discovery documents and supports compatible packet frames over two network carriers. |
| [Custom transports](https://github.com/elchemista/ex_gip/blob/main/guides/custom-transports.md) | Application-owned framing and delivery. A standalone gRPC adapter demonstrates the shared signed-packet boundary. |
| [MCP and A2A](a2a/README.md) | MCP stdio implementation with scoped tools. A2A mapping design. |
| [Spectre and Pulse](pulse/README.md) | Executable Spectre integration in a separate Mix project. Pulse mapping design. |
| [GAM and RIM](gam/README.md) | Adapter design for local admission and bilateral relationship history. |

A GIP capability remains a proposal surface in every adapter. Binding a peer key, mapping an agent session or publishing a tool grants no ability to commit effects in the recipient's domain. See the [core specification](../SPECIFICATION.md).
