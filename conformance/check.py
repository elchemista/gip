"""Validate the GIP corpus against an offline Draft 2020-12 registry."""
from hashlib import sha256
import json
from pathlib import Path
from urllib.parse import urlsplit

from jsonschema import Draft202012Validator, FormatChecker
from referencing import Registry, Resource

ROOT = Path(__file__).resolve().parents[1]
SERVICE = ROOT / "profiles/service"


def read(path):
    def unique(pairs):
        obj = dict(pairs)
        if len(pairs) != len(obj):
            raise ValueError(f"duplicate object member in {path}")
        return obj

    return json.loads(path.read_bytes(), object_pairs_hook=unique)


def variant(case):
    doc = read(ROOT / case["document"])
    for pointer, value in case["set"].items():
        parts = pointer[1:].split("/")
        parent = doc
        for part in parts[:-1]:
            parent = parent[int(part)] if isinstance(parent, list) else parent[part]
        key = int(parts[-1]) if isinstance(parent, list) else parts[-1]
        parent[key] = value
    return doc


def service_card_conforms(card, manifest):
    advertised = {(cap["id"], cap["version"]) for cap in card["capabilities"]}
    contracts = {(cap["id"], cap["version"]) for cap in manifest["capabilities"]}
    interfaces = {
        (iface["protocol"], iface["transport"], iface.get("profile"), iface["url"])
        for iface in card["interfaces"]
    }
    references = [card["manifest"]]
    for iface in card["interfaces"]:
        references.append(iface["url"])
        if "schema" in iface:
            references.append(iface["schema"])
    return (
        card["id"] == manifest["identity"]["id"]
        and len(advertised) == len(card["capabilities"])
        and advertised <= contracts
        and len(interfaces) == len(card["interfaces"])
        and all(valid_service_reference(reference) for reference in references)
    )


def valid_service_reference(reference):
    try:
        url = urlsplit(reference)
        if not url.scheme:
            return reference.startswith("/") and not reference.startswith("//")
        port = url.port
        return bool(url.hostname) and (port is None or 1 <= port <= 65535)
    except ValueError:
        return False


def check():
    core = {p.name.split(".")[0]: read(p) for p in (ROOT / "schemas").glob("*.json")}
    service_card = read(SERVICE / "service-card.schema.json")
    schemas = list(core.values()) + [
        read(p) for p in (ROOT / "examples").rglob("*.schema.json")
    ] + [service_card]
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
        assert validator(core[case["schema"]]).is_valid(variant(case)) == case["valid"], case["name"]

    service_cases = read(SERVICE / "conformance.json")
    card_validator = validator(service_card)
    for case in service_cases:
        card = variant(case)
        manifest = read(ROOT / case["manifest"])
        valid = card_validator.is_valid(card) and service_card_conforms(card, manifest)
        assert valid == case["valid"], case["name"]

    print(
        f"{len(schemas)} schemas, {len(cases)} structural vectors, "
        f"{len(service_cases)} Service Card vectors and all example bindings passed."
    )


if __name__ == "__main__":
    check()
