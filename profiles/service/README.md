# Governed Service Interface

**Optional GIP 0.1 profile.** A Service Card lets applications, organizations and agents discover a governed service and choose a compatible interface. Each service publishes its own card and applies its own policy. A central directory is optional.

## Try a service on your computer

The card is the place to find a service's name, capability versions and
contact addresses. The manifest describes the exact request and outcome
contracts. To see the difference, compare the [example Service Card](example.json)
with the [manifest it describes](../../examples/alpha-beta/manifest.json).
The card advertises `capacity.search@1.0`. The manifest explains which input
and output schemas it uses and which relationship and purpose the gateway checks.

With `gip` and the ExGIP checkout side by side, run the Animalia demo from
ExGIP. It uses a different example capability, `animals.report@1.0`.

```sh
cd ../ex_gip
mix deps.get
mix run examples/governed_service.exs
```

The demo reads the public card, sends a report using REST and waits for local
approval. It uses MCP to read the outcome for the same request ID. Run
`make reference` back in `gip` to exercise the sample against the reference
implementation and check that its bundled card schema matches this profile.

## Discovery

Publish the card as `application/json` at `GET /.well-known/gip-service.json` on the service origin. Validate it against the [Service Card schema](service-card.schema.json) with format assertions and the offline GIP schema catalog. [Example Service Card](example.json)

- `specification` identifies the wire profile as `gip.service/0.1`. `id` MUST be the canonical identity advertised by the referenced GIP manifest. `name`, `description`, `type` and `domains` are display and discovery metadata. A card can use `platform` as its display type independently of the manifest identity type.
- `manifest` points to the GIP manifest, which publishes the capability contracts and governance requirements. Its conventional path is `/.well-known/gip-manifest`. Consumers MUST establish trust in the manifest and peer identity as described by the core specification. A deployment can require authentication to obtain the manifest. [GIP core](../../SPECIFICATION.md)
- `capabilities` lists the versions the service chooses to advertise publicly. Every pair of `id` and `version` MUST occur at most once and be present in the referenced manifest. An empty list is valid. Only expose identifiers, descriptions and schemas approved for the audience on any public surface. An adapter MAY perform additional discovery after authentication under current local policy.
- `governance` provides optional descriptive claims about local authority, consent and auditability. The publisher MUST describe its deployed policy accurately. Discovery grants no invocation, admission or execution permission.
- `interfaces` lists the enabled interfaces in the publisher's preference order. Consumers SHOULD select the first compatible interface that local policy permits. Each combination of `protocol`, `transport`, `profile` and `url` MUST occur at most once. Consumers MUST skip interfaces they cannot interpret.

Resolve an origin-relative URL against the trusted card origin. For `websocket`, use `wss` with the same authority and path. Network URLs MUST have a host and MUST exclude credentials, query strings and fragments. An explicit port MUST be in the range 1 to 65535. A consumer MUST establish trust in any other origin before connecting or passing credentials, including during redirects. Endpoint discovery supplies addresses. Peer authentication and key provisioning still follow the selected binding and deployment policy.

## Interfaces

| Protocol | Transport | Profile | URL semantics |
| --- | --- | --- | --- |
| `gip` | `https` | Optional native binding identifier | Signed packet endpoint |
| `gip` | `websocket` | Optional native binding identifier | WebSocket upgrade endpoint for signed packet frames |
| `rest` | `https` | Optional | Capability API base URL. `schema` is the OpenAPI document for that interface. |
| `mcp` | `streamable-http` | `standard` or `kinetic` | MCP endpoint for the declared profile |

The native GIP interfaces use the signed protocol and its signed outcome retrieval. The OpenAPI document that describes native packets remains independently available where deployed. A REST `schema` describes capability operations and their input contracts. [Native HTTP, OpenAPI and WebSocket binding](../openapi/README.md)

Other protocol or transport tokens can identify extensions. An extension defines its own interaction and status mapping. [A2A message exchange](../a2a/README.md), [Pulse message exchange](../pulse/README.md)

## Adapter authority and lifecycle

REST and MCP terminate at the service. They MUST authenticate the caller using the deployment's binding and derive a trusted local authority context. A proposal supplies capability input and an interaction identifier. Identity, permitted purposes, applicable relations and evidence must come from trusted local processing. An adapter MUST preserve the origin of the proposal. A locally mediated request cannot claim a native GIP signature from the REST or MCP client.

All entry points for the same capability apply its versioned input and output contracts, local admission and execution decisions, and the same interaction lifecycle. Authentication covers identity. Discovery and status disclosure each require the applicable local authorization. Invocation is subject to independent review before an effect can commit.

The local projection includes `request_id`, `status` and `sequence`. It can include a stable `reason` and a validated, disclosable `output` when the status is `completed`. Local projections are delivered by the authenticated adapter. Their trust comes from that binding. Native recipients continue to use signed observations and callers verify each event in sequence. [GIP lifecycle and reconciliation](../../SPECIFICATION.md#5-observable-lifecycle)

The client supplies `request_id` as a case-sensitive ASCII token with 1 to 128 characters. The first is alphanumeric. The rest can also include `.`, `_`, `:` or `-`. The receiver scopes this identifier to the verified caller and service. Repeating the same proposal under the same ID MUST preserve the original interaction. A changed proposal under an existing ID MUST produce a conflict. After a timeout, clients recover status using the original ID. An `uncertain` result may require reconciliation by the receiver before the interaction can complete or fail.

## REST

The following paths are relative to the REST base URL. Post a JSON object with `request_id` and `input`. The API authenticates invocation, discovery and status independently from the public card.

| Method and path | Purpose |
| --- | --- |
| `GET /openapi.json` | Describe the published REST surface and capability payloads |
| `GET /capabilities` | List capabilities visible to the current caller |
| `POST /capabilities/{id}/{version}` | Submit the versioned proposal |
| `GET /requests/{request_id}` | Retrieve the caller's current interaction projection |

A submission returns an authenticated projection. A pending submission can return HTTP 202. Status retrieval returns HTTP 200 when a projection is available and authorized. HTTP 409 indicates a conflicting reuse of the interaction identifier. An HTTP success code conveys successful exchange of the projection. The `status` records the execution outcome.

## MCP

The service exposes `tools/list` and `tools/call` through the MCP Streamable HTTP endpoint. Possible tools and their descriptions follow the caller's discovery scope. The profile uses the platform's authentication context for listing, proposal submission and status. JSON-RPC `id` correlates a protocol response. `request_id` identifies a governed interaction across follow-up calls. [MCP Streamable HTTP](https://modelcontextprotocol.io/specification/2025-11-25/basic/transports), [MCP tools](https://modelcontextprotocol.io/specification/2025-11-25/server/tools)

In `standard`, every visible capability version has an individual tool with `{ "request_id": "…", "input": {…} }` arguments. Use the `inputSchema` for the precise payload. The tool result presents the local lifecycle projection, including the capability-specific output when available. `gip.request.status` takes `{ "request_id": "…" }` to retrieve a previous interaction.

The capability tool name is `{id}.v{version}` if it contains only MCP tool name characters, is at most 128 bytes and is outside the reserved `gip.capability.` namespace. Otherwise the name uses `gip.capability.` followed by the lowercase hexadecimal SHA-256 digest of the UTF-8 bytes of `{id}@{version}`. Consumers discover names through `tools/list`.

In `kinetic`, exactly four tools serve the visible semantic registry. The Kinetic interpreter maps a command to a versioned capability and its input slots. The resulting proposal follows the same validation, authorization and lifecycle rules.

| Tool | Arguments and behavior |
| --- | --- |
| `action.language` | `{}` returns the grammar. |
| `action.dictionary` | `{}` returns the visible vocabulary. |
| `action.discover` | `query` and optional `limit` return matching capability entries. |
| `action.command` | `cmd`, `request_id` and optional `operation: "submit"` submit a proposal. `operation: "status"` and the same `request_id` recover its projection. |
