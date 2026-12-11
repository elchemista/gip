# Conformance corpus

Run `make check PYTHON=.venv/bin/python` from the repository root after installing the dependencies in requirements.txt and the pinned Lean toolchain. With the sibling Elixir checkout and its Mix dependencies installed, `make reference` checks that the packaged schemas, example bytes and vectors match this repository, then runs the gateway tests and demonstration.

## Structural vectors

Each entry in [structure.json](structure.json) starts with the document at a repository-relative path. Replace or add the values at the given JSON pointers in `set`, validate against the named core schema and compare the boolean to `valid`. The pointers in this corpus use unescaped property names and numeric array indexes. [check.py](check.py) also validates every complete example exchange and its capability payload contracts. It performs no network schema resolution.

[Service Card vectors](../profiles/service/conformance.json) apply the same mutations and validate the optional card schema, interface and capability uniqueness, and consistency with the fixture manifest. The checks run as part of `make contracts`.

## Interaction vectors

Each entry in [interactions.json](interactions.json) starts a fresh receiver for the Alpha–Beta example. Apply the optional shallow `patch` before serializing the request. Preserve those exact bytes throughout the case. Install the active relation, pin the advertised contracts and initialize the clock to 2029-01-01T00:00:00Z. For a well-formed locally addressed request, install a trusted positive review with approved status and the example evidence, scoped to the serialized bytes.

Execute each step and compare its result to the corresponding `expect` entry. A result is a status optionally followed by a colon and reason, the literal `ok` for a successful local update, or `error:` followed by a rejection code.

| Step | Operation |
| --- | --- |
| receive | Deliver the signed request, including repeated delivery of the original bytes. |
| advance | Review the request or, if already admitted, recheck and execute. |
| close, reopen | Close the current episode or install generation 4 as active. |
| stale_confirm | Try to reinstate the original active generation. |
| deadline | Set the local time to the exact request deadline. |
| approve, wait, deny_approval | Replace the local review with approved, pending or denied approval respectively. |
| deny, alternative, unverify | Replace the local review with permission refused, an alternative proposed or an empty verified-evidence list respectively. |
| conflict | Append a space to the body and sign again with the same sender key. |
| tamper | Append a space after signing and present the original signature. |

[detached.json](detached.json) contains the public key, expected digest and serialized fields for an independently generated Ed25519 fixture. A binding implementation can verify it without a private key. The Elixir tests additionally cover projection gaps, wrong digests, conflicting events, incompatible output, uncertain results, simultaneous delivery and restart recovery.
