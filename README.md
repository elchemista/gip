# Governed Interoperability Protocol

[![CI](https://github.com/elchemista/gip/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/elchemista/gip/actions/workflows/ci.yml)

GIP defines how one domain requests a capability from another and verifies the result. A domain can be a service, organization or agent runtime. Alpha requests an allocation from Beta. Alpha controls what it discloses. Beta controls whether it performs the allocation. Each domain keeps its own records, resources and policy.

**GIP 0.1 is a working draft.** In the reference implementation, an accepted message first produces a receipt. A local reviewer can require evidence or approval. The recipient checks its authority again before it commits an effect. The caller follows a signed sequence of outcomes and can resume it after a timeout or restart.

## Start here

| Read | What it covers |
| --- | --- |
| [Concept and walkthrough](docs/CONCEPT.md) | Three independent domains, one interaction at a time |
| [Specification](SPECIFICATION.md) | The six primitives and the rules for identity, authority, replay and lifecycle |
| [Manifesto](MANIFESTO.md) | The design commitments behind the protocol |
| [Example manifest](examples/alpha-beta/manifest.json) | A capability, its input and output contracts, and its policy requirements |
| [Governed Service Interface](profiles/service/README.md) | Service Card discovery and interface selection for governed capabilities |
| [Bindings and profiles](profiles/README.md) | Signed messages over HTTP or WebSocket, OpenAPI discovery, MCP and Spectre |
| [Lean model](lean/README.md) | The proofs, their assumptions and their relationship to the runtime |
| [Conformance corpus](conformance/README.md) | Reusable fixtures for parser, signature and behavior checks |

## Verify

```sh
python3 -m venv .venv
.venv/bin/python -m pip install -r conformance/requirements.txt
make check PYTHON=.venv/bin/python
```

The check uses an offline schema catalog, verifies the example exchanges and builds the Lean proofs. Install the pinned Lean toolchain using Elan, or supply `LAKE=/path/to/lake` to Make.

GitHub Actions runs conformance and builds the Lean proofs whenever `main` is updated.

To run the reference tests with sibling checkouts, install the Elixir dependencies and run `make reference`. It compares the bundled copies of the schemas, examples and vectors before exercising the implementation. Use `make quality` for compilation, Credo, Dialyzer and ExDoc. Use `make spectre` after installing the optional example dependencies. For a live loopback example, run the following.

```sh
cd ../ex_gip
mix deps.get
mix run examples/http_websocket.exs
```

The ExGIP guide includes gateway setup, a local policy adapter, code for swapping carriers and the commands for the full verification suite. [ExGIP guide](https://github.com/elchemista/ex_gip)
