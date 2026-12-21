import importlib.util
import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location(
    "validate_engine_adoption_contract",
    ROOT / "scripts" / "validate-engine-adoption-contract.py",
)
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


class EngineAdoptionContractTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.contract = json.loads(
            (ROOT / "config" / "engine-adoption-contract.json").read_text(encoding="utf-8")
        )
        cls.schema = json.loads(
            (ROOT / "schemas" / "engine-adoption-contract.schema.json").read_text(encoding="utf-8")
        )

    def test_checked_in_contract_is_valid(self):
        self.assertEqual(MODULE.validate(self.contract, self.schema), [])

    def test_provider_repositories_are_canonical(self):
        providers = {item["id"]: item for item in self.contract["providers"]}
        self.assertEqual(
            providers["bdfs"]["repository"],
            "Interested-Deving-1896/btrfs-dwarfs-framework",
        )
        self.assertEqual(providers["kport"]["repository"], "Interested-Deving-1896/KPort")
        self.assertEqual(
            providers["ies"]["repository"],
            "Interested-Deving-1896/Incus-Engine-Subsystem",
        )

    def test_intake_never_executes_provider_code_or_mutates_storage(self):
        safety = self.contract["safety"]
        self.assertFalse(safety["provider_execution_during_intake"])
        self.assertFalse(safety["package_script_execution_during_intake"])
        self.assertFalse(safety["storage_mutation_during_validation"])

    def test_publication_and_import_are_separately_gated(self):
        safety = self.contract["safety"]
        self.assertTrue(safety["import_requires_separate_authorization"])
        self.assertTrue(safety["publication_requires_separate_authorization"])
        self.assertTrue(safety["mirror_propagation_requires_separate_authorization"])

    def test_provider_conformance_is_not_overstated(self):
        providers = {item["id"]: item for item in self.contract["providers"]}
        self.assertEqual(
            providers["bdfs"]["contract_status"],
            "consumer-mapped-provider-conformance-pending",
        )
        self.assertEqual(
            providers["kport"]["contract_status"],
            "consumer-mapped-provider-conformance-pending",
        )

    def test_mutable_intake_is_rejected(self):
        changed = json.loads(json.dumps(self.contract))
        changed["safety"]["require_immutable_source_revision"] = False
        self.assertTrue(MODULE.validate(changed, self.schema))


if __name__ == "__main__":
    unittest.main()
