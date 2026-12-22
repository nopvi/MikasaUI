"""Regression tests; no live windows or compositor are changed."""

from copy import deepcopy
from importlib.machinery import SourceFileLoader
from importlib.util import module_from_spec, spec_from_loader
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import Mock, patch


SCRIPT = Path(__file__).resolve().parents[1] / "scripts" / "qs-window-action"
LOADER = SourceFileLoader("window_actions", str(SCRIPT))
SPEC = spec_from_loader(LOADER.name, LOADER)
actions = module_from_spec(SPEC)
LOADER.exec_module(actions)


def window(address="0xabc", workspace_name="3", **overrides):
    result = {
        "address": address, "pid": 100, "stableId": address,
        "initialClass": "foot", "class": "foot", "title": "Terminal",
        "mapped": True, "pinned": False, "focusHistoryID": 0,
        "workspace": {"id": 3, "name": workspace_name}
    }
    result.update(overrides)
    return result


class WindowActionsTest(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.path = Path(self.temporary.name) / "windows.json"
        self.clients = [window()]
        self.active = self.clients[0]["address"]
        self.current_workspace = {"id": 9, "name": "9"}
        paths = patch.object(actions, "state_paths", return_value=(self.path, self.path.with_suffix(".lock")))
        query = patch.object(actions, "query", side_effect=self.query)
        dispatch = patch.object(actions, "dispatch")
        for patcher in (paths, query, dispatch):
            self.addCleanup(patcher.stop)
            result = patcher.start()
        self.dispatch = result

    def query(self, name):
        if name == "clients":
            return deepcopy(self.clients)
        if name == "activewindow":
            return {"address": self.active} if self.active else {}
        if name == "activeworkspace":
            return deepcopy(self.current_workspace)
        raise AssertionError("Unexpected query: " + name)

    def park(self, client):
        client["workspace"] = {"id": -99, "name": actions.MINIMIZED_WORKSPACE}

    def saved(self):
        return json.loads(self.path.read_text())

    def test_minimize_saves_origin_and_does_not_follow(self):
        actions.operate("minimize")
        self.assertEqual(self.saved()["0xabc"]["workspace"], {"id": 3, "name": "3"})
        self.assertIn('follow = false', self.dispatch.call_args.args[0])
        self.assertIn('window = "address:0xabc"', self.dispatch.call_args.args[0])
        self.assertIn(actions.MINIMIZED_WORKSPACE, self.dispatch.call_args.args[0])

    def test_restore_returns_to_original_workspace(self):
        actions.operate("minimize")
        self.park(self.clients[0])
        self.dispatch.reset_mock()
        actions.operate("restore", "0xabc")
        self.assertIn('workspace = "3", follow = true', self.dispatch.call_args_list[0].args[0])
        self.assertIn('hl.dsp.focus', self.dispatch.call_args_list[1].args[0])
        self.assertEqual(self.saved(), {})

    def test_multiple_minimized_windows_keep_separate_origins(self):
        actions.operate("minimize", "0xabc")
        self.park(self.clients[0])
        second = window("0xdef", "work", pid=200)
        second["workspace"] = {"id": -2, "name": "work"}
        self.clients.append(second)
        actions.operate("minimize", "0xdef")
        self.park(second)
        self.assertEqual(len(self.saved()), 2)
        self.dispatch.reset_mock()
        actions.operate("restore", "0xdef")
        self.assertIn('workspace = "name:work"', self.dispatch.call_args_list[0].args[0])
        self.assertIn("0xabc", self.saved())
        self.assertNotIn("0xdef", self.saved())

    def test_no_active_window_is_a_noop(self):
        self.active = None
        actions.operate("minimize")
        self.dispatch.assert_not_called()
        self.assertFalse(self.path.exists())

    def test_closed_window_is_a_noop(self):
        actions.operate("maximize", "0xdef")
        self.dispatch.assert_not_called()

    def test_maximize_targets_the_requested_window(self):
        actions.operate("maximize", "ABC")
        self.dispatch.assert_called_once_with(
            'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle", window = "address:0xabc" })'
        )

    def test_already_minimized_is_not_overwritten(self):
        actions.operate("minimize")
        original = self.saved()
        self.park(self.clients[0])
        self.dispatch.reset_mock()
        actions.operate("minimize", "0xabc")
        self.dispatch.assert_not_called()
        self.assertEqual(self.saved(), original)

    def test_pinned_window_is_unpinned_then_repinned(self):
        self.clients[0]["pinned"] = True
        actions.operate("minimize")
        self.assertIn('action = "off"', self.dispatch.call_args_list[0].args[0])
        self.park(self.clients[0])
        self.clients[0]["pinned"] = False
        self.dispatch.reset_mock()
        actions.operate("restore", "0xabc")
        self.assertIn('action = "on"', self.dispatch.call_args_list[1].args[0])

    def test_failed_minimize_clears_record(self):
        self.dispatch.side_effect = RuntimeError("move failed")
        with self.assertRaisesRegex(RuntimeError, "move failed"):
            actions.operate("minimize")
        self.assertEqual(self.saved(), {})

    def test_corrupt_state_still_allows_recovery(self):
        self.path.write_text("not JSON")
        self.park(self.clients[0])
        actions.operate("restore", "0xabc")
        self.assertIn('workspace = "9"', self.dispatch.call_args_list[0].args[0])
        self.assertEqual(self.saved(), {})

    def test_reused_address_does_not_restore_stale_origin(self):
        actions.operate("minimize")
        self.park(self.clients[0])
        self.clients[0]["stableId"] = "replacement"
        self.dispatch.reset_mock()
        actions.operate("restore", "0xabc")
        self.assertIn('workspace = "9"', self.dispatch.call_args_list[0].args[0])

    def test_restore_without_address_chooses_latest(self):
        actions.operate("minimize")
        self.park(self.clients[0])
        second = window("0xdef", pid=200)
        self.clients.append(second)
        actions.operate("minimize", "0xdef")
        self.park(second)
        self.dispatch.reset_mock()
        actions.operate("restore")
        self.assertIn('window = "address:0xdef"', self.dispatch.call_args_list[0].args[0])

    def test_normal_menu_selection_only_focuses(self):
        actions.operate("restore", "0xabc")
        self.dispatch.assert_called_once_with('hl.dsp.focus({ window = "address:0xabc" })')

    def test_menu_cancellation_and_unrecognized_input_do_nothing(self):
        for returncode, output in ((1, ""), (0, 'arbitrary window\n')):
            with self.subTest(returncode=returncode):
                with patch.object(actions.subprocess, "run", return_value=Mock(returncode=returncode, stdout=output)):
                    actions.menu()
                self.dispatch.assert_not_called()

    def test_minimized_picker_filters_and_restores_selected_window(self):
        actions.operate("minimize")
        self.park(self.clients[0])
        self.clients.append(window("0xdef", pid=200))

        def choose(command, **kwargs):
            self.assertEqual(command[0], "fuzzel")
            self.assertEqual(len(kwargs["input"].splitlines()), 1)
            self.assertIn("Minimized · 3", kwargs["input"])
            return Mock(returncode=0, stdout=kwargs["input"])

        self.dispatch.reset_mock()
        with patch.object(actions.subprocess, "run", side_effect=choose):
            actions.menu(only_minimized=True)
        self.assertIn('workspace = "3"', self.dispatch.call_args_list[0].args[0])

    def test_address_validation_and_workspace_names(self):
        for value in ("", "0x0", 'abc" }); os.execute("bad")', "../file"):
            with self.subTest(value=value), self.assertRaises(ValueError):
                actions.normalized_address(value)
        self.assertEqual(actions.workspace_target({"id": 4, "name": "4"}), "4")
        self.assertEqual(actions.workspace_target({"name": "coding"}), "name:coding")
        self.assertEqual(actions.workspace_target({"name": "special:music"}), "special:music")
        self.assertEqual(actions.lua_string('test"\\\n'), '"test\\"\\\\\\010"')
        self.assertEqual(actions.lua_string("日本語"), '"日本語"')


class DispatcherResponseTest(unittest.TestCase):
    def test_zero_exit_code_does_not_hide_dispatcher_errors(self):
        with patch.object(actions.subprocess, "run", return_value=subprocess.CompletedProcess([], 0, "invalid window", "")):
            with self.assertRaisesRegex(RuntimeError, "invalid window"):
                actions.dispatch("ignored")


if __name__ == "__main__":
    unittest.main()
