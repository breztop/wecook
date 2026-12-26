import tempfile
from pathlib import Path
import unittest
from export_resources import make_closure, release_preset, temporary_preset

class ResourceClosure(unittest.TestCase):
    def test_closure_and_fallback(self):
        with tempfile.TemporaryDirectory() as path:
            root = Path(path)
            a = root / 'assets/ingredients'
            a.mkdir(parents=True)
            (a/'a.tscn').write_text('res://assets/ingredients/a.glb"')
            (a/'a.glb').touch()
            (a/'unused.glb').touch()
            script = root/'app.gd'
            script.write_text('const FOOD_PATHS = {0: "res://assets/ingredients/a.tscn"}')
            roots, fallback = make_closure(root)
            self.assertFalse(fallback)
            self.assertEqual(roots, ['app.gd','assets/ingredients/a.glb','assets/ingredients/a.tscn'])
            script.write_text('var p = "res://assets/ingredients/" + key')
            roots, fallback = make_closure(root)
            self.assertTrue(fallback)
            self.assertIn('assets/ingredients/unused.glb', roots)
    def test_restore(self):
        with tempfile.TemporaryDirectory() as path:
            preset = Path(path)/'export_presets.cfg'
            original = 'export_filter="all_resources"\n'
            preset.write_text(original)
            selective = release_preset(original, ['x.gd'], False)
            with self.assertRaises(ValueError):
                with temporary_preset(preset, selective):
                    self.assertIn('res://x.gd', preset.read_text())
                    raise ValueError()
            self.assertEqual(preset.read_text(), original)

if __name__ == "__main__":
    unittest.main()
