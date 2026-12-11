LAKE ?= lake
PYTHON ?= python3

.PHONY: check contracts proofs
check: contracts proofs
contracts:
	$(PYTHON) conformance/check.py
proofs:
	cd lean && $(LAKE) build

EX_GIP ?= ../ex_gip
.PHONY: reference
reference:
	diff -ru schemas "$(EX_GIP)/priv/schemas"
	diff profiles/service/service-card.schema.json "$(EX_GIP)/priv/profiles/service/service-card.schema.json"
	diff -ru examples "$(EX_GIP)/examples/data"
	diff conformance/interactions.json "$(EX_GIP)/test/vectors/interactions.json"
	diff conformance/structure.json "$(EX_GIP)/test/vectors/structure.json"
	diff conformance/detached.json "$(EX_GIP)/test/vectors/detached.json"
	cd "$(EX_GIP)" && mix format --check-formatted && mix test --warnings-as-errors --cover && mix run examples/federation.exs && mix run examples/http_websocket.exs && mix run examples/governed_service.exs && mix run examples/a2a.exs

.PHONY: quality spectre grpc
quality:
	cd "$(EX_GIP)" && mix compile --warnings-as-errors && mix credo --strict && mix dialyzer && mix docs --warnings-as-errors

spectre:
	cd "$(EX_GIP)/examples/spectre" && mix test --warnings-as-errors && mix run demo.exs

grpc:
	cd "$(EX_GIP)/examples/grpc" && mix test --warnings-as-errors && mix run demo.exs
