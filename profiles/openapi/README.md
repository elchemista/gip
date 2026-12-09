# HTTP and OpenAPI binding

This profile carries the detached Ed25519 packet as a JSON body. An implementation can mount the surface at a configured base path. The table shows the reference paths at the root.

| Endpoint | Purpose |
| --- | --- |
| `GET /openapi.json` | OpenAPI 3.1 description of the HTTP endpoint, frame shapes and advertised capability IDs |
| `GET /.well-known/gip-manifest` | The publisher's GIP manifest |
| `POST /gip` | Submit a packed request or retrieve one signed observation |
| `GET /gip/ws` | WebSocket upgrade for the same packet exchange |

A successful submission returns HTTP 202 and `{"accepted":true}`. An authenticated fetch returns HTTP 200 and a packed signed outcome when the event is available and disclosure is permitted. An application can publish a manifest and OpenAPI description for discovery and provision the trusted identity, keys and schemas separately. [OpenAPI 3.1.1](https://spec.openapis.org/oas/v3.1.1.html)

WebSocket clients send one JSON text frame per packed request. For each frame, the server replies with the acceptance object, a packed outcome or an error object. The reference client opens a connection for each exchange. A persistent connection can reuse the same protocol by keeping one exchange in flight per connection. The signed request key and the caller's journal determine continuity over reconnects and carrier changes.

Use HTTPS or WSS for private exchanges. The detached binding specifies message integrity and origin. Network identity, certificate verification and controls at the listener belong to the carrier. The [reference example](../../../ex_gip/examples/http_websocket.exs) starts a loopback listener on an assigned port and moves an interaction between HTTP and WebSocket.
