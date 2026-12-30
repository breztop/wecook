"""Regression for combined Godot output gate; no engine required."""
import tempfile
import unittest
from pathlib import Path
import subprocess
import sys

from check_godot_logs import inspect

SCRIPT = "Invalid call. Nonexistent function 'shoreline_x' in base 'Node3D (finale_motion.gd)'."
MARKER = "WORLD31_FINALE 355 checks 0 failures"


class LogGateTests(unittest.TestCase):
    def test_script_error_despite_success_marker(self):
        text = f"\x1b[31mSCRIPT ERROR: {SCRIPT}\x1b[0m\n{MARKER}\n"
        result = inspect(text, [MARKER], [SCRIPT])
        self.assertEqual(result[0], [(1, SCRIPT)])
        self.assertEqual(result[4], [])
        self.assertFalse(result[2])

    def test_non_script_review_exact(self):
        data = "ERROR: actual warning\nERROR: actual warning suffix\nWARNING: leak\n"
        script, errors, accepted, warnings, missing = inspect(data, ["end"], ["actual warning"])
        self.assertEqual(errors, [(2, "actual warning suffix")])
        self.assertEqual(accepted, [(1, "actual warning")])
        self.assertEqual(warnings, [(3, "leak")])
        self.assertEqual(missing, ["end"])
        self.assertFalse(script)

    def test_command_exit_and_stderr(self):
        gate = Path(__file__).with_name("check_godot_logs.py")
        with tempfile.TemporaryDirectory() as temp:
            log = Path(temp) / "combined.log"
            base = [sys.executable, str(gate), "--log", str(log), "--require", MARKER, "--", sys.executable, "-c"]
            good = f"print({MARKER!r})"
            bad = f"import sys; print({MARKER!r}); print({'SCRIPT ERROR: '+SCRIPT!r}, file=sys.stderr)"
            for code, expected in ((good, 0), (bad, 1), ("import sys; sys.exit(3)", 1),
                                   (good+"; raise SystemExit(2)", 1)):
                with self.subTest(code=code):
                    process = subprocess.run(base + [code], capture_output=True)
                    self.assertEqual(process.returncode, expected, process.stdout.decode())
            self.assertIn(MARKER, log.read_text())

if __name__ == "__main__":
    unittest.main()
