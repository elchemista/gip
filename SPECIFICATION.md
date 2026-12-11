# Governed Interoperability Protocol 0.1

**Working draft.** The capitalized terms MUST, MUST NOT, SHOULD and MAY express conformance requirements. The JSON Schemas specify document shape. This text specifies the checks involving local authority, multiple documents, time and history. The profiles identify additional assumptions for particular bindings.

## 1. Participants and primitives

A domain is an autonomous decision boundary. Its authenticated identity owns a local namespace and a journal. Discovery MAY use a trusted directory, a configured endpoint or a bilateral exchange. A deployment MUST establish which identity controls a manifest and which keys may speak for it before trusting advertised endpoints or schemas.

| Primitive | Contract | Meaning at the boundary |
| --- | --- | --- |
| Identity | identity.schema.json | Stable domain identifier, type and display name. A domain can represent its own humans or agents internally. |
| Capability | capability.schema.json | Versioned operation with pinned input and output contracts, purposes, effects and entry conditions. |
| Relation | relation.schema.json | A local observation of a bilateral agreement, including its parties, kind, stable ID, generation and state. |
| Request | request.schema.json | Immutable proposal from an identified caller to a single recipient. |
| Evidence | evidence.schema.json | Referenceable claim with an issuer, kind, subject, content digest and validity bound. |
| Outcome | outcome.schema.json | Authenticated observation from the recipient, tied to the exact request and its progress. |

Implementations MUST accept only supported versions. Version 0.1 uses UTF-8 JSON with unique member names in every object. Comparisons of identifiers, member names and capability versions are exact and case sensitive. Domain IDs in this draft are lowercase HTTPS origins from the restricted grammar in the identity schema. Deployments MUST register them explicitly. A human-readable name has no role in authentication. Use a new protocol version or a negotiated binding for incompatible changes.

## 2. Capability manifest

The publisher supplies its identity, endpoint and binding, governance profile, authority mode and list of capabilities. Only the publisher can authorize execution at its boundary. The pair of capability ID and version MUST be unique within its manifest. The request names that pair as `id@version`. Input and output are absolute schema IDs. A publisher MUST give changed contract semantics a new version. Participants MUST pin schemas and the corresponding capability versions locally for all outstanding requests. A schema ID is a lookup key. Dereferencing a URI supplied by an unknown caller is outside discovery.

The endpoint URL is an absolute URI interpreted by the advertised binding. The `gip.detached.v1` endpoint uses HTTPS. A custom binding defines the meaning of its own endpoint URI and the framing for exchanging packets. Receivers authenticate the signed domain identity independently of how the carrier addresses an endpoint.

Purposes are exact accepted values. Effects list the possible application-level resource changes. An empty list requires a read-only operation. A query MUST declare an empty list. Protocol bookkeeping such as receipt and audit recording is independent of those changes. The relation kind is mandatory. Each listed evidence kind is required. Approval can be `none`, `required` or `conditional`. Conditional approval requires a positive local decision to waive or acquire approval. A domain MAY impose stricter conditions. All operations in this draft require idempotent handling by request identity.

## 3. Relations, evidence and authority

The recipient MUST match both parties, kind, ID, exact positive generation and active state against its local registry. A party can bootstrap its registry from a verified agreement. Within a generation the allowed changes are proposed to active, proposed to closed and active to closed. A duplicate observation is harmless. Closure is final for that generation. Reopening requires a strictly greater generation after closure. The parties and kind remain bound to the stable ID. A remote relationship document alone MUST NOT change the local registry.

Evidence references resolve under an agreement between the parties. The verifier MUST authenticate the issuer, verify the referenced content against its digest, check the exact subject and purpose, check expiry and applicable revocation or provenance requirements, and decide whether the claim supports this request. A receiver MAY request additional information when a reference cannot yet be verified. Local reviewers MAY record a scoped verification result bound to the request digest. Changing the request bytes invalidates that binding. A signature authenticates the issuer's statement. Its factual reliability requires a local decision.

Any local delegation MUST restrict the parent scope by intersection with the requested scope. The core wire format carries no executable delegation. A foreign mandate, grant, prompt, instruction in a payload or published capability MUST NOT install local authority.

## 4. Message identity and intake

The interaction key is the ordered triple `(from, to, request.id)`. The content binding is lowercase hexadecimal SHA-256 over the **exact original UTF-8 request body**, including whitespace. Senders MUST preserve those bytes for retransmission. Intermediaries that re-encode JSON must encapsulate and recover the original bytes. The sample digests include the final newline of the corresponding file.

1. Before transmission the sender MUST govern the disclosure of the selected input, purpose, evidence references and destination. Store the request durably so an ambiguous send can be retried under the same key.
2. Authenticate the message, bind the signer to the claimed sender, check the addressed domain and reject self-addressed traffic in this profile. Verify the supported contract before recording a receipt. Authentication covers the entire message, including the version, recipient and deadline. Malformed, unauthenticated or misrouted traffic yields a binding-level error.
3. Atomically claim the request key in the recipient's durable inbox. A byte-identical duplicate returns the existing observation while its history is retained and MUST NOT re-run the handler. Different bytes under a bound key produce `id_conflict` and MUST leave the original record intact. A retired key rejects repeated and altered deliveries.
4. For a new request emit sequence 1, `received`. A receipt records custody. Assessment of the capability, application input, purpose, relation, evidence, approval, deadline and local permission follows. Even an expired proposal can be receipted and reported as expired.
5. Recheck all execution conditions at the local effect boundary, ordering local revocation against the decision to act. The validity interval ends exclusively at `expires_at` in UTC. If the receiver cannot establish freshness, it MUST withhold execution. An effective local revocation before that boundary blocks the operation. Later revocation does not undo a committed effect. Other domains can learn of a revocation only after propagation.

An unauthenticated error MUST NOT disclose prior outcomes. An authenticated duplicate may recover an existing outcome after expiry, subject to current disclosure policy. A transport receipt or HTTP success code alone MUST NOT advance admission or execution.

## 5. Observable lifecycle

The recipient owns the event sequence. Each new event increments its sequence by one from 1. Every outcome MUST reverse the request's endpoints, name its request ID in `relates_to`, include its request digest and carry an event ID. The immutable event position is the request key plus sequence. Replaying a position with changed bytes is an `event_conflict`. An event ID is scoped to its interaction and MUST identify one event. Use a fresh request ID for changed terms or new input.

| Previous state | Permitted next observation |
| --- | --- |
| No receipt | received |
| received, needs_information, awaiting_approval | needs_information, awaiting_approval, admitted, alternative, declined, expired |
| admitted | Any review result above, or completed, failed, uncertain |
| uncertain | completed or failed, after reconciliation |
| alternative, declined, expired, completed, failed | Terminal |

Repeated delivery of an existing event consumes no sequence number. `needs_information` means verification can resume, for example when evidence already referenced becomes available. `awaiting_approval` means a local review is pending. `alternative` closes this proposal so that the parties can agree on changed terms under a new ID. `admitted` records a current local decision. `completed` requires a confirmed result matching the pinned output schema. `failed` requires a known unsuccessful result. `uncertain` records an attempted effect whose result requires investigation. A transport timeout alone conveys no new receiver state.

The caller MUST verify the sender, recipient, request ID, digest, sequence, transition and completed output before advancing its projection. A sequence gap requires recovery of the missing observations. A duplicate historical event is acknowledged idempotently. Terminal observations are immutable. Receipt of a remote outcome is evidence for a new local decision if the caller plans further effects.

## 6. Durability, errors and reconciliation

Each participant owns its inbox, outbox, policy and resources. A receiver MUST atomically coordinate its local effect with its durable completion record, or use an idempotent external effect identifier and a recoverable intent log. When the result of an external effect cannot be established, the receiver MUST preserve the obligation, expose uncertainty and reconcile with the effect owner before issuing a terminal observation. Blindly retrying an ambiguous effect can duplicate it. Disconnection changes neither a local commitment nor a recorded outcome.

An unresolved event gap can be recovered by requesting observations from the last contiguous sequence. The concrete retrieval operation belongs to the binding. Deployments MUST retain request-key tombstones while an old request could still be accepted. If full history is deleted under a retention policy, previously used keys MUST NOT be reopened for execution. A recipient can reserve the key with a compact tombstone and refuse a new proposal when its key capacity is exhausted. Pending and unresolved effects retain their reconciliation information. Deployments that promise restart or outage recovery MUST use storage that preserves these guarantees through the relevant failures. Any disclosure of an outcome or replayed request requires a current outbound decision.

| Condition | Observable handling |
| --- | --- |
| Unsupported shape, peer, destination or signature | Reject before acceptance |
| Conflicting request or event bytes | Reject conflict and preserve journal |
| Missing capability, incompatible input, disallowed purpose, inactive relation or refused permission | Decline with a machine-readable reason |
| Unresolved evidence or approval | Report the matching waiting state |
| Deadline reached before execution | Expire |
| Invalid computed output before a local commit | Discard staged change and report failure |
| Invalid remote output, a gap or an impossible transition | Keep the caller's prior projection and reconcile |

Reason codes are opaque stable tokens. Participants MUST support unknown reason codes within a recognized status. A receiver can minimize the detail disclosed to its peer.

A binding can implement retrieval with a signed control packet scoped to the caller, recipient, original body digest and requested sequence. A retrieval is an authenticated read under local disclosure policy. It never advances the receiver's state. Carrier acknowledgements and retrieval errors leave the last verified caller projection in place. See the [detached binding](profiles/detached.md) for interoperable fields.

## 7. Privacy and deployment

Use pairwise resource references when possible. Keep private evidence and internal ledgers local. Bind a disclosure decision to the recipient, purpose and content. Authenticate attestations and treat remote text strictly as data. Bindings MUST define authentication, integrity, replay handling, key selection and confidentiality in transit for sensitive material. Key possession alone is insufficient to identify a domain without a trusted mapping. A deployment owns its key rotation, time source, retention, recovery and local authorization decisions. GIP cannot enforce downstream erasure or prove the truth of an issuer's claim.

## 8. Conformance

A **contract reader** validates the supported schemas with format assertions and checks manifest capability uniqueness. A **recipient** additionally implements authenticated intake, current local gates, durable idempotency, lifecycle reporting and effect coordination. A **caller** governs disclosure, preserves bytes and validates the entire outcome chain. A binding declares which roles and effect guarantees it supplies. Optional profiles extend those roles without granting authority. Test assertions and model assumptions are recorded in the [conformance corpus](conformance/README.md) and [proof guide](lean/README.md).

The normative JSON dialect is [JSON Schema Draft 2020-12](https://json-schema.org/draft/2020-12). Deployments can publish a Service Card for discovery under the optional [Governed Service Interface profile](profiles/service/README.md). See the [profile index](profiles/README.md) for the detached binding and integration mappings.
