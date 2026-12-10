"""Regression tests for the ChromiumOS stage3 board contract."""
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]
BOARD_DIR = ROOT / "unified-image-server" / "chromiumos-stage3" / "boards"


def read_board(path: Path) -> dict[str, str]:
    values: dict[str, str] = {}
    for raw_line in path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        values[key.strip()] = value.strip().strip('"').strip("'")
    return values


class ChromiumOSBoardContractTests(unittest.TestCase):
    def test_expected_container_boards_exist(self) -> None:
        for name in ("reven", "arm64-generic"):
            with self.subTest(board=name):
                self.assertTrue((BOARD_DIR / f"{name}.conf").is_file())

    def test_board_identity_and_architecture_are_consistent(self) -> None:
        expected = {
            "reven": ("amd64", "x86_64-cros-linux-gnu", "x86_64"),
            "arm64-generic": ("arm64", "aarch64-cros-linux-gnu", "arm64"),
        }
        for board, (arch, chost, bootstrap_arch) in expected.items():
            with self.subTest(board=board):
                config = read_board(BOARD_DIR / f"{board}.conf")
                self.assertEqual(config.get("BOARD"), board)
                self.assertEqual(config.get("ARCH"), arch)
                self.assertEqual(config.get("CHOST"), chost)
                self.assertEqual(config.get("BOOTSTRAP_ARCH"), bootstrap_arch)
                self.assertRegex(config.get("BOOTSTRAP_URL", ""), r"^https://")
                self.assertIn("PROFILE_PATH", config)

    def test_board_names_are_safe_path_components(self) -> None:
        for path in BOARD_DIR.glob("*.conf"):
            with self.subTest(path=path.name):
                self.assertRegex(path.stem, r"^[a-z0-9][a-z0-9-]*$")
                config = read_board(path)
                board = config.get("BOARD", "")
                self.assertRegex(board, r"^[a-z0-9][a-z0-9-]*$")


if __name__ == "__main__":
    unittest.main()
