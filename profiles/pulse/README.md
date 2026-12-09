# Spectre integration and Pulse messaging design

Provision a local mapping between GIP domains and authenticated Pulse addresses. Place the detached packet in `payload.data`. Use `payload.type = gip.request` for a proposal `gip.event_request` for a signed retrieval and `gip.outcome` for an observation. Select Pulse `query` for a declared query or an event retrieval, `request` for an effectful operation and `inform` for an observation. Validate both envelopes and verify agreement between their mapped endpoints.

Keep the Pulse message ID and GIP request ID separately. For a pulled outcome, set Pulse `relates_to` to the retrieval message ID and the signed GIP `relates_to` to the original GIP request ID. Retain the mapping for retry and recovery. Pulse routing and connection authorization precede local capability admission. Wrapping the original bytes preserves their digest across transports. [Pulse envelope v1](https://github.com/elchemista/spectre_pulse/blob/main/priv/schema/pulse-envelope-v1.schema.json) · [Delivery and security](https://github.com/elchemista/spectre_pulse/blob/main/docs/DELIVERY_AND_SECURITY.md)

A Spectre Activity can retain the request key, current sequence and pending approval. Resume the activity on a verified observation. A timeout schedules reconciliation. Each simultaneous interaction has a separate request key and continuation.

The [Spectre reference example](../../../ex_gip/examples/spectre/README.md) runs a managed Spectre agent using real tool invocations and reviewed local authority. It uses GIP requests for remote proposals and verified observations to resume local work. The proposed Pulse transport mapping above can carry those same packets.
