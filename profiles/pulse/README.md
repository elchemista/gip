# Spectre integration and Pulse messaging

Provision a local mapping between GIP domains and authenticated Pulse addresses. The Pulse host MUST authenticate the peer, resolve the local target and verify that both match the Pulse envelope and signed GIP endpoints before dispatching. The GIP gateway applies the detached binding and local policy to the original packet bytes.

| Payload type | Pulse act | Payload data |
| --- | --- | --- |
| `gip.request` | `query` for a pinned query capability, `request` for an effectful capability | `packet` |
| `gip.event_request` | `query` | `packet` |
| `gip.accepted` | `inform` | `accepted: true` |
| `gip.outcome` | `inform` | `packet` |
| `gip.unavailable` | `inform` | `reason: "unknown_event"` |

Each payload data field in the table is a single property of the `payload.data` object. `packet` contains Base64 of the original packed detached bytes. The authenticated application reply MUST set Pulse `relates_to` to the inbound Pulse envelope ID. For an outcome, the signed GIP `relates_to`, `request_digest` and `sequence` MUST also match the signed retrieval. The caller verifies the signed observation before advancing its GIP projection. An authenticated `gip.accepted` acknowledges intake. An authenticated `gip.unavailable` indicates a currently absent observation. [Pulse envelope v1](https://github.com/elchemista/spectre_pulse/blob/main/priv/schema/pulse-envelope-v1.schema.json), [Delivery and security](https://github.com/elchemista/spectre_pulse/blob/main/docs/DELIVERY_AND_SECURITY.md)

Pulse message IDs scope individual round trips. Transport retries within a round trip reuse the same envelope ID. A new exchange can have a different Pulse ID while using the original signed GIP request key for replay or observation.

A Spectre Activity can retain the request key, current sequence and pending approval. Resume the activity on a verified observation. A timeout schedules reconciliation. Each simultaneous interaction has a separate request key and continuation.

The Pulse adapter takes host callbacks for the round trip, packet inspection and GIP gateway dispatch. The reference Spectre Stack integration uses signed GIP proposals and observations with supervised Activities. [Pulse adapter guide](../../../../spectre/spectre_pulse/docs/GIP.md), [Spectre GIP](../../../spectre_gip/README.md), [Spectre reference example](../../../ex_gip/examples/spectre/README.md)
