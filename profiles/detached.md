# Detached Ed25519 binding

**Binding ID** `gip.detached.v1`. The two JSON string members of a transport packet are `body` and `signature`. Encode each with standard padded Base64 (RFC 4648, section 4). Reject malformed packets and duplicate JSON members. Decoding the body yields the exact UTF-8 bytes of one request, event request or outcome. The body itself names the protocol version and addressed domains.

Sign the concatenation of the seven ASCII bytes `GIP/0.1`, one zero byte and the unmodified body bytes using pure Ed25519. The signature is 64 bytes before Base64 encoding. The receiver selects a locally trusted public key for the claimed sender, verifies the signature over those same bytes, and checks its own identity against the signed destination. The untrusted sender field is only a key lookup hint until verification succeeds. The request content digest is computed over the body alone.

Each outcome is signed separately and carries the digest of the request. Bind outcomes to the stored request, enforce contiguous sequence and reject a changed event at a known position. A late outcome can report work actually committed before a deadline. The caller verifies it against the durable request and event history.

This binding supplies origin and integrity. Use an authenticated confidential carrier when exchanging private content. Deployment agreements define peer key provisioning, rotation, admission to the endpoint, traffic limits and retention. The reference implementation uses directly pinned keys and supports local, HTTP and WebSocket transfer of serialized packets. See the [HTTP and OpenAPI binding](openapi/README.md).

The signature and encoding algorithms are defined in [RFC 8032](https://www.rfc-editor.org/rfc/rfc8032) and [RFC 4648](https://www.rfc-editor.org/rfc/rfc4648).

## Pull a signed observation

A caller that journals a request can ask the recipient for a specific observation with a signed [event request](../schemas/event-request.schema.json). This control document includes `gip`, `type: "event_request"`, the original `from` and `to`, `relates_to`, `request_digest`, `sequence` and its own `expires_at`. The retrieval deadline is independent of the original proposal deadline.

Before signing the retrieval, the caller applies its local disclosure policy. The recipient verifies the control document, its signer, expiry and destination. It searches only the inbox slot for that sender, recipient and request ID, matches the original body digest and finds the requested sequence. It applies current disclosure policy before signing the returned observation. Unknown, stale and mismatched retrievals yield an unavailable observation. A valid repeated retrieval never changes the interaction or authorizes execution.

ExGIP issues retrievals valid for 60 seconds and accepts a positive remaining lifetime of up to 120 seconds on the recipient's clock. This gives deployments a bounded window for clock skew. Retrieval expiry and size limits apply at the binding boundary. Carriers may send unsigned transport errors. The caller can treat those as unavailable transport or data and keep its last verified position.
