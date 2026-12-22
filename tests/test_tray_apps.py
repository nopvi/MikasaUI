"""Regression tests for safely managing system-tray application processes."""

from importlib.machinery import SourceFileLoader
from importlib.util import module_from_spec, spec_from_loader
from pathlib import Path
import os
import signal
from types import SimpleNamespace
import unittest
from unittest.mock import patch


SCRIPT = Path(__file__).resolve().parents[1] / "scripts" / "qs-tray-app"
LOADER = SourceFileLoader("tray_apps", str(SCRIPT))
SPEC = spec_from_loader(LOADER.name, LOADER)
tray_apps = module_from_spec(SPEC)
LOADER.exec_module(tray_apps)


class TrayAppTest(unittest.TestCase):
    def test_registered_items_parses_busctl_string_array(self):
        with patch.object(
            tray_apps,
            "busctl",
            return_value='as 2 "org.example.App/StatusNotifierItem" ":1.23/Item"',
        ):
            self.assertEqual(
                tray_apps.registered_items(),
                ["org.example.App/StatusNotifierItem", ":1.23/Item"],
            )

    def test_item_identifier_and_title_must_match_before_killing(self):
        with (
            patch.object(
                tray_apps,
                "registered_items",
                return_value=["org.example.App/StatusNotifierItem"],
            ),
            patch.object(tray_apps, "item_properties", return_value=("example", "App")),
            patch.object(tray_apps, "service_pid") as service_pid,
            patch.object(tray_apps, "send_terminate") as send_terminate,
        ):
            with self.assertRaisesRegex(RuntimeError, "no longer running"):
                tray_apps.kill("example", "Different app")
            service_pid.assert_not_called()
            send_terminate.assert_not_called()

    def test_kill_targets_only_matching_tray_item_owner(self):
        with (
            patch.object(
                tray_apps,
                "registered_items",
                return_value=[
                    "org.example.App/StatusNotifierItem",
                    "org.other.App/StatusNotifierItem",
                ],
            ),
            patch.object(
                tray_apps,
                "item_properties",
                side_effect=[("example", "Example App"), ("other", "Other App")],
            ),
            patch.object(tray_apps, "service_pid", return_value=(4242, ":1.123")) as service_pid,
            patch.object(tray_apps, "send_terminate", return_value=True) as send_terminate,
        ):
            tray_apps.kill("example", "Example App")
        service_pid.assert_called_once_with("org.example.App")
        send_terminate.assert_called_once_with(4242, ":1.123")

    def test_pidfd_kill_requires_same_user_and_current_dbus_owner(self):
        with (
            patch.object(Path, "stat", return_value=SimpleNamespace(st_uid=1000)),
            patch.object(os, "getuid", return_value=1000),
            patch.object(os, "pidfd_open", return_value=8),
            patch.object(tray_apps, "busctl", return_value="u 4242") as busctl,
            patch.object(signal, "pidfd_send_signal") as pidfd_send_signal,
            patch.object(os, "close") as close,
        ):
            self.assertTrue(tray_apps.send_terminate(4242, ":1.123"))
        busctl.assert_called_once_with(
            "call",
            tray_apps.DBUS_SERVICE,
            tray_apps.DBUS_PATH,
            tray_apps.DBUS_INTERFACE,
            "GetConnectionUnixProcessID",
            "s",
            ":1.123",
        )
        pidfd_send_signal.assert_called_once_with(8, signal.SIGTERM)
        close.assert_called_once_with(8)

    def test_pidfd_does_not_signal_a_reused_pid(self):
        with (
            patch.object(Path, "stat", return_value=SimpleNamespace(st_uid=1000)),
            patch.object(os, "getuid", return_value=1000),
            patch.object(os, "pidfd_open", return_value=8),
            patch.object(tray_apps, "busctl", return_value="u 9999"),
            patch.object(signal, "pidfd_send_signal") as pidfd_send_signal,
            patch.object(os, "close") as close,
        ):
            self.assertFalse(tray_apps.send_terminate(4242, ":1.123"))
        pidfd_send_signal.assert_not_called()
        close.assert_called_once_with(8)

    def test_other_user_process_is_never_terminated(self):
        with (
            patch.object(Path, "stat", return_value=SimpleNamespace(st_uid=2000)),
            patch.object(os, "getuid", return_value=1000),
            patch.object(os, "pidfd_open") as pidfd_open,
            patch.object(tray_apps, "busctl", return_value="u 4242"),
            patch.object(signal, "pidfd_send_signal") as pidfd_send_signal,
        ):
            with self.assertRaisesRegex(PermissionError, "another user"):
                tray_apps.send_terminate(4242, ":1.123")
        pidfd_open.assert_called_once_with(4242)
        pidfd_send_signal.assert_not_called()


if __name__ == "__main__":
    unittest.main()
