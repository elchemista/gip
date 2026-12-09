# A governed interaction across three domains

Alpha asks Beta to allocate a unit of capacity. Beta consults Gamma, which owns the underlying reservation. Beta can correlate both interactions because it knows how its two trading partners identify the resource. The three domains share capability contracts and bilateral agreements. Each maintains its own keys, policies and records.

```mermaid
sequenceDiagram
    participant A as Alpha
    participant B as Beta
    participant G as Gamma
    A->>B: Signed allocation request (AB generation 3)
    B-->>A: Transport accepted
    A->>B: Signed fetch for sequence 1
    B-->>A: Signed receipt
    B->>G: Signed reservation request (BG generation 3)
    G-->>B: Signed receipt, admission and completion via separate fetches
    Note over B: Map Gamma's outcome to local evidence for the allocation
    A->>B: Resume from the last verified sequence
    B-->>A: Signed review and completion events in order
    A->>B: Retry the original request bytes
    B-->>A: Transport accepted
```

## From discovery to effect

1. **Find a capability.** Alpha pins Beta's manifest and the input and output schemas for `allocation.request@1.0`. The manifest identifies accepted purposes, applicable agreement, effects and evidence. Alpha supplies its reference for the resource and an explicit deadline.
2. **Transfer a proposal.** Alpha decides that it may send this information to Beta. Its gateway records and signs the body. Beta checks the sender key and signed destination, then inserts the request and its first receipt in one transaction. A carrier returns acceptance once that transaction commits.
3. **Apply local governance.** Beta checks the manifest, agreement generation, deadline and payload. Its reviewer needs evidence from Gamma, so Beta records `needs_information`. Its coordinator issues a second request under a different relationship and local disclosure decision. Gamma receives only the data needed for that request.
4. **Verify and execute.** Gamma's admission and execution occupy separate journal positions. Beta retrieves and verifies the signed events and maps the completed reservation to a local evidence claim. Beta then admits Alpha's allocation. A fresh review at execution checks that the original relationship, evidence, approval and permission still apply.
5. **Observe and resume.** Alpha fetches each event by signed request, starting at the next expected sequence. Beta can disclose an event only under its current outbound policy. Alpha updates its projection after verifying the signature, endpoints, request digest, sequence, transition and output schema.

Browse the [example documents](../examples/), run the [three-domain walkthrough](../../ex_gip/examples/federation.exs), or switch carriers in the [network example](../../ex_gip/examples/http_websocket.exs).

## Separate responsibilities

| Component | Owned decisions or state |
| --- | --- |
| Carrier | Deliver opaque packets and report transport errors. HTTP and WebSocket can carry the same bytes. |
| Caller gateway | Check disclosure, sign and journal the proposal, verify observations and retain the position in the sequence. |
| Recipient gateway | Authenticate, deduplicate, apply local governance and record observations. |
| Local application | Verify evidence and approvals, implement handlers and choose when to advance the inbox. |
| Coordinator | Link independent requests, track obligations and reconcile interrupted work. An MCP host or agent runtime can play this role. |

## If an interaction is interrupted

| Observation | Recovery |
| --- | --- |
| Alpha loses the acknowledgement | Retry the exact saved bytes with the original handle. The recipient preserves the first body bound to that key. |
| Beta restarts after committing | Its resource state and completion recover together. Alpha can pull the signed completion over either carrier. |
| The agreement closes while approval is pending | A later execution check sees the closed generation. Work under a new generation uses a new request. |
| A caller receives a future sequence | Keep the prior projection. Resume at the next expected position and verify each event in order. |
| Access to an outcome is withdrawn | The recipient applies its current disclosure policy on the next retrieval. |
| Gamma completed and Beta declines | Gamma's commitment persists. A release requires its own governed operation and outcome. |
| An external effect reports an uncertain result | Preserve the obligation, reconcile against the original effect and publish a terminal observation when its result is known. |

The reference inbox worker handles transactional local effects. Applications coordinating a downstream reservation and a later allocation can persist their own association and reconciliation obligations. GIP records each exchange independently.
