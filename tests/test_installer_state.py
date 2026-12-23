import importlib.util
import unittest
from pathlib import Path

MODULE_PATH = Path(__file__).resolve().parents[1] / "tools" / "installer-state.py"
SPEC = importlib.util.spec_from_file_location("installer_state", MODULE_PATH)
installer_state = importlib.util.module_from_spec(SPEC)
assert SPEC.loader is not None
SPEC.loader.exec_module(installer_state)


class InstallerStateTests(unittest.TestCase):
    def test_reads_booted_and_staged_deployments(self):
        status = {
            "deployments": [
                {
                    "origin": "ostree-unverified-registry:ghcr.io/wayblueorg/hyprland:latest",
                    "staged": True,
                },
                {
                    "origin": "fedora:fedora/44/x86_64/sway-atomic",
                    "booted": True,
                },
            ]
        }
        self.assertEqual(
            installer_state.parse_status(status),
            (
                "fedora:fedora/44/x86_64/sway-atomic",
                "ostree-unverified-registry:ghcr.io/wayblueorg/hyprland:latest",
            ),
        )

    def test_reads_signed_image_without_pending_deployment(self):
        status = {
            "deployments": [
                {
                    "origin": "ostree-image-signed:docker://ghcr.io/wayblueorg/hyprland:latest",
                    "booted": True,
                    "staged": False,
                }
            ]
        }
        self.assertEqual(
            installer_state.parse_status(status),
            (
                "ostree-image-signed:docker://ghcr.io/wayblueorg/hyprland:latest",
                "-",
            ),
        )

    def test_supports_container_image_reference(self):
        status = {
            "deployments": [
                {
                    "container-image-reference": "ostree-image-signed:docker://ghcr.io/wayblueorg/hyprland:latest",
                    "booted": True,
                }
            ]
        }
        self.assertEqual(
            installer_state.parse_status(status),
            (
                "ostree-image-signed:docker://ghcr.io/wayblueorg/hyprland:latest",
                "-",
            ),
        )

    def test_requires_a_booted_deployment(self):
        with self.assertRaises(ValueError):
            installer_state.parse_status({"deployments": []})


if __name__ == "__main__":
    unittest.main()
