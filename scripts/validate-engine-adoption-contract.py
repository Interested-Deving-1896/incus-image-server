#!/usr/bin/env python3
"""Validate the Incus Image Server external-engine adoption declaration.

Uses only the Python standard library so PR validation is deterministic and
does not execute provider code or require network access.
"""
from __future__ import annotations

import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
CONTRACT = ROOT / "config" / "engine-adoption-contract.json"
SCHEMA = ROOT / "schemas" / "engine-adoption-contract.schema.json"

EXPECTED = {
    "bdfs": ("Interested-Deving-1896/btrfs-dwarfs-framework", "versioned-artifact-manifest"),
    "kport": ("Interested-Deving-1896/KPort", "resolved-package-set-manifest"),
    "ies": ("Interested-Deving-1896/Incus-Engine-Subsystem", "components-yml-registry"),
}


def validate(contract: dict, schema: dict) -> list[str]:
    errors: list[str] = []
    if schema.get("$schema") != "https://json-schema.org/draft/2020-12/schema":
        errors.append("schema must declare JSON Schema draft 2020-12")
    if not isinstance(contract.get("contract_version"), str):
        errors.append("contract_version must be a string")
    consumer = contract.get("consumer", {})
    if consumer.get("ownership") != "consumer":
        errors.append("consumer ownership must remain consumer")
    if consumer.get("publication_requires_separate_authorization") is not True:
        errors.append("publication must require separate authorization")

    providers = contract.get("providers", [])
    by_id = {p.get("id"): p for p in providers if isinstance(p, dict)}
    if set(by_id) != set(EXPECTED):
        errors.append("providers must contain exactly bdfs, kport, and ies")
    for provider_id, (repository, mode) in EXPECTED.items():
        provider = by_id.get(provider_id)
        if provider is None:
            continue
        if provider.get("repository") != repository:
            errors.append(f"{provider_id}: unexpected authoritative repository")
        if provider.get("integration_mode") != mode:
            errors.append(f"{provider_id}: unexpected integration mode")
        if not provider.get("responsibilities"):
            errors.append(f"{provider_id}: responsibilities must be declared")
        if not provider.get("required_fields"):
            errors.append(f"{provider_id}: required_fields must be declared")

    bdfs = by_id.get("bdfs", {})
    if bdfs.get("contract_status") != "consumer-mapped-provider-conformance-pending":
        errors.append("BDFS provider conformance must not be claimed prematurely")
    kport = by_id.get("kport", {})
    if kport.get("contract_status") != "consumer-mapped-provider-conformance-pending":
        errors.append("KPort provider conformance must not be claimed prematurely")
    ies = by_id.get("ies", {})
    if ies.get("registry_path") != "components.yml":
        errors.append("IES components.yml must remain the authoritative registry")

    safety = contract.get("safety", {})
    required_true = (
        "require_immutable_source_revision", "require_sha256", "require_provenance",
        "reject_unsafe_archives", "import_requires_separate_authorization",
        "publication_requires_separate_authorization",
        "mirror_propagation_requires_separate_authorization",
    )
    for key in required_true:
        if safety.get(key) is not True:
            errors.append(f"safety.{key} must be true")
    for key in ("provider_execution_during_intake", "package_script_execution_during_intake",
                "storage_mutation_during_validation"):
        if safety.get(key) is not False:
            errors.append(f"safety.{key} must be false")
    if safety.get("discovery") != "read-only" or safety.get("validation") != "offline-read-only":
        errors.append("discovery and validation must remain read-only")

    order = contract.get("pipeline_order", [])
    expected_order = [
        "kport-package-set-resolution",
        "bdfs-os-build-and-artifact-production",
        "ies-component-and-target-compatibility",
        "incus-image-server-read-only-intake-and-adaptation",
        "explicit-publication-authorization",
        "incus-image-consumption",
    ]
    if order != expected_order:
        errors.append("pipeline_order does not preserve the required ownership sequence")
    return errors


def main() -> int:
    try:
        contract = json.loads(CONTRACT.read_text(encoding="utf-8"))
        schema = json.loads(SCHEMA.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        print(f"ERROR: unable to read contract/schema: {exc}", file=sys.stderr)
        return 2
    errors = validate(contract, schema)
    if errors:
        for error in errors:
            print(f"ERROR: {error}", file=sys.stderr)
        return 1
    print("Engine adoption contract: valid (offline/read-only)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
