"""Validate the GIP corpus against an offline Draft 2020-12 registry."""
from copy import deepcopy
from hashlib import sha256
import json
from pathlib import Path

from jsonschema import Draft202012Validator, FormatChecker
from referencing import Registry, Resource

ROOT = Path(__file__).resolve().parents[1]


def read(path):
    def unique(pairs):
        obj = dict(pairs)
        if len(pairs) != len(obj):
            raise ValueError(f"duplicate object member in {path}")
        return obj

    return json.loads(path.read_bytes(), object_pairs_hook=unique)


def check():
    core = {p.name.split(".")[0]: read(p) for p in (ROOT / "schemas").glob("*.json")}
    schemas = list(core.values()) + [
        read(p) for p in (ROOT / "examples").rglob("*.schema.json")
    ]
    registry = Registry().with_resources(
        (s["$id"], Resource.from_contents(s)) for s in schemas
    )
    for schema in schemas:
        Draft202012Validator.check_schema(schema)

    def validator(schema):
        return Draft202012Validator(schema, registry=registry, format_checker=FormatChecker())

    for manifest_path in sorted((ROOT / "examples").glob("*/manifest.json")):
        folder = manifest_path.parent
        for kind in ("manifest", "relation", "request", "evidence", "outcome", "event-request"):
            validator(core[kind]).validate(read(folder / f"{kind}.json"))
        manifest = read(manifest_path)
        r = read(folder / "request.json")
        e = read(folder / "outcome.json")
        query = read(folder / "event-request.json")
        rel = read(folder / "relation.json")
        evidence = read(folder / "evidence.json")
        caps = {c["id"] + "@" + c["version"]: c for c in manifest["capabilities"]}
        assert len(caps) == len(manifest["capabilities"])
        for c in caps.values():
            for side in ("input", "output"):
                registry.contents(c[side])
        cap = caps[r["capability"]]
        for field, data in [("input", r["input"]), ("output", e["output"])]:
            validator(registry.contents(cap[field])).validate(data)
        assert e["request_digest"] == sha256((folder / "request.json").read_bytes()).hexdigest()
        assert (e["to"], e["from"], e["relates_to"]) == (r["from"], r["to"], r["id"])
        assert (query["from"], query["to"], query["relates_to"]) == (r["from"], r["to"], r["id"])
        assert (query["request_digest"], query["sequence"]) == (e["request_digest"], e["sequence"])
        assert r["to"] == manifest["identity"]["id"]
        assert set(rel["parties"]) == {r["from"], r["to"]}
        assert all(rel[k] == v for k, v in r["relation"].items())
        assert rel["state"] == "active" and rel["kind"] == cap["governance"]["relation"]
        assert r["purpose"] in cap["governance"]["purposes"]
        assert evidence["id"] in r["evidence_refs"]
        assert evidence["kind"] in cap["governance"]["evidence"]

    cases = read(ROOT / "conformance/structure.json")
    for case in cases:
        doc = deepcopy(read(ROOT / case["document"]))
        for pointer, value in case["set"].items():
            parts = pointer[1:].split("/")
            parent = doc
            for part in parts[:-1]:
                parent = parent[int(part)] if isinstance(parent, list) else parent[part]
            key = int(parts[-1]) if isinstance(parent, list) else parts[-1]
            parent[key] = value
        assert validator(core[case["schema"]]).is_valid(doc) == case["valid"], case["name"]
    print(f"{len(schemas)} schemas, {len(cases)} structural vectors and all example bindings passed.")


if __name__ == "__main__":
    check()
