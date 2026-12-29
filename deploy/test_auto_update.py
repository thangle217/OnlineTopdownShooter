"""Run from deploy/ with python3 -B -m unittest test_auto_update."""
import io
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import Mock, patch

import auto_update as app

SHA = "f" * 40
REF = app.IMAGE + "@sha256:" + "1" * 64


class Rollout(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.addCleanup(os.chdir, os.getcwd())
        os.chdir(tmp.name)
        self.env = Path(".env")
        self.env.write_text("DOMAIN=example.org\nOUTPOST_IMAGE=old\nMAX_ROOMS=1\n")
        self.event = dict(event="push", head_branch="main", status="completed",
                          conclusion="success", head_sha=SHA)
        self.installed = "0" * 40
        self.image_revision = SHA
        self.run = self.mock(app, "run")
        self.run.side_effect = self.execute
        self.mock(app, "output").side_effect = self.docker
        self.mock(app.shutil, "disk_usage").return_value = Mock(free=3 * 1024**3)
        self.mock(app, "urlopen").side_effect = lambda *a, **k: io.BytesIO(
            json.dumps(dict(workflow_runs=[self.event])).encode())

    def mock(self, obj, name):
        p = patch.object(obj, name)
        self.addCleanup(p.stop)
        return p.start()

    def execute(self, *args):
        if args[0] == "sh":
            self.assertEqual(args, ("sh", "./update.sh", REF))
            self.installed = SHA

    def docker(self, *args):
        if args[1] == "compose":
            return "abc123"
        if args[1] == "inspect":
            return "healthy sha256:abc123"
        if args[1] == "info":
            return "/var/lib/docker"
        if "RepoDigests" in args[-2]:
            return json.dumps([REF])
        return self.image_revision if args[-1] == REF else self.installed

    def test_success_pins_env_and_repeated_checks_skip(self):
        app.update()
        app.update()
        self.assertEqual(self.env.read_text(), f"DOMAIN=example.org\nOUTPOST_IMAGE={REF}\nMAX_ROOMS=1\n")
        self.assertEqual(self.run.call_count, 2)
        self.run.assert_any_call("docker", "pull", app.IMAGE + ":" + SHA)

    def test_unapproved_or_incomplete(self):
        for key, value in [("event", "pull_request"), ("head_branch", "dev"),
                           ("conclusion", "failure"), ("status", "in_progress")]:
            with patch.dict(self.event, {key: value}):
                app.update()
        self.run.assert_not_called()

    def test_superseded_during_pull(self):
        self.run.side_effect = lambda *args: self.event.update(head_sha="8" * 40)
        app.update()
        self.assertEqual(self.run.call_count, 1)

    def test_wrong_revision(self):
        self.image_revision = "1" * 40
        with self.assertRaises(RuntimeError):
            app.update()
        self.assertEqual(self.run.call_count, 1)

    def test_rollback_blocks_bad_release_but_not_next_push(self):
        self.run.side_effect = [None, subprocess.CalledProcessError(1, "update.sh")]
        with self.assertRaises(subprocess.CalledProcessError):
            app.update()
        with self.assertRaisesRegex(RuntimeError, "blocked"):
            app.update()
        self.assertIn("OUTPOST_IMAGE=old", self.env.read_text())
        self.assertEqual(self.run.call_count, 2)
        self.event.update(head_sha="9" * 40)
        self.assertEqual(app.release(), "9" * 40)

    def test_lock_busy_does_not_pin(self):
        self.run.side_effect = None
        app.update()
        self.assertIn("OUTPOST_IMAGE=old", self.env.read_text())
        self.assertFalse(app.FAILED.exists())

    def test_invalid_revision(self):
        self.event.update(head_sha="latest")
        with self.assertRaises(ValueError):
            app.update()
        self.run.assert_not_called()

    def test_low_space(self):
        app.shutil.disk_usage.return_value.free = 1
        with self.assertRaisesRegex(RuntimeError, "Docker disk"):
            app.update()
        self.run.assert_not_called()
