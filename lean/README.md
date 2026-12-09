# Verified receiver semantics

From this directory, run `lake build`. The package pins Lean 4.36.0, imports only `Std` and builds [GIP.lean](GIP.lean) as its default target.

One immutable key identifies the authenticated sender, receiver, original request, capability, purpose, relation generation and expiry. A receiver record contains its observable phase and effect-attempt count. Each step samples a local policy view. Views can differ between admission and execution. Arbitrary finite traces include repeated deliveries, disconnections, waiting, denial, revocation between steps, completion and reconciliation. The model combines both wire waiting states into one phase.

| Property | Theorems in GIP.lean |
| --- | --- |
| Sovereignty | `execution_requires_current_authority`, `later_denial_blocks_execution` |
| Identity and replay | `duplicate_preserves_binding`, `conflict_preserves_binding`, `at_most_one_attempt` |
| Causality | `causal_binding` checks the reversed endpoints, parent ID and content binding |
| Attenuation | `attenuation`, `two_hop_attenuation` |
| Evidence and approval | `remote_receipt_has_no_effect`, `admission_precedes_execution`, `execution_requires_current_authority` |
| Continuity and finality | `continuity`, `terminal_stable` |
| Revocation and deadline | `revoked_or_stale_blocks_execution` |
| Composition | `other_interactions_unchanged`, `federation_safe` |
| Independent outbound disclosure and inbound execution decisions | `exchange_accounted`, `two_domain_authority` |
| Scoped observation retrieval | `pull_needs_current_disclosure`, `pull_rejection_for_another_caller`, `expired_pull_rejected` |
| Retention and irreversible key reservation | `retirement_preserves_reservation`, `retired_key_rejects_reuse`, `retention_is_idempotent` |
| A successful trace | `completion_possible` |

The inductive invariant says that an open record has made zero execution attempts and every reachable record has made at most one. A reconcile step may resolve an uncertain observation and preserves the attempt counter. A disconnected step preserves the entire record. The federation theorem lifts the invariant to a family of records when one receiver takes a permitted step. Each receiver is allowed a different policy.

The exchange model composes a sender, an authenticated delivery and a recipient. It uses two independently indexed policy histories. For every trace that reaches an execution attempt, there is a source observation permitting disclosure and a destination observation authorizing the effect. Network delays require neither shared clocks nor simultaneous policies.

## Assumptions and correspondence

Names and content identities are abstract natural numbers. The write-once inbox slot models atomic binding of a transport key to exact content. The transition system assumes authenticated identity mapping, a sound local time observation, verified evidence, an accurate local policy view and an atomic effect boundary. `evidenceOK` and `approvalOK` are predicates supplied by the receiver. An attempt can end in failure. An authorized attempt does not imply a successful external effect.

The result is a safety proof for this model. JSON parsing, the cryptographic implementation, SQLite durability on actual hardware and deployment policy require separate validation. The proof makes no eventual-delivery or eventual-approval assumption and establishes no liveness guarantee. ExGIP is a separately tested implementation. A machine-checked refinement from its executable code, or a composition proof importing other governance libraries, would require a further model.
