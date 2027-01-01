import tempfile
import subprocess
import sys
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
    def test_cafe_transitive_and_optional(self):
        with tempfile.TemporaryDirectory() as path:
            root = Path(path)
            cafe = root / 'assets/cafe'
            cafe.mkdir(parents=True)
            (cafe/'drink.tscn').write_text('res://assets/cafe/cup.tscn"')
            (cafe/'cup.tscn').write_text('res://assets/cafe/cup.glb"')
            (cafe/'cup.glb').touch()
            (cafe/'unused.glb').touch()
            script = root/'app.gd'
            script.write_text('extends Node')
            roots, fallback = make_closure(root)
            self.assertFalse(fallback)
            self.assertEqual(roots, ['app.gd'])
            script.write_text('const DRINK = preload("res://assets/cafe/drink.tscn")')
            roots, fallback = make_closure(root)
            self.assertFalse(fallback)
            self.assertEqual(roots, ['app.gd', 'assets/cafe/cup.glb', 'assets/cafe/cup.tscn', 'assets/cafe/drink.tscn'])
            script.write_text('var p = "res://" + "assets/cafe/" + key')
            roots, fallback = make_closure(root)
            self.assertTrue(fallback)
            self.assertIn('assets/cafe/unused.glb', roots)
    def test_shared_equipment_dependency(self):
        with tempfile.TemporaryDirectory() as path:
            root = Path(path)
            equipment = root / 'assets/equipment'
            equipment.mkdir(parents=True)
            (equipment/'sink.glb').touch()
            (equipment/'unused.glb').touch()
            cafe = root / 'assets/cafe'
            cafe.mkdir()
            (cafe/'counter.tscn').write_text('res://assets/equipment/sink.glb"')
            (root/'level.tscn').write_text('res://assets/cafe/counter.tscn"')
            roots, fallback = make_closure(root)
            self.assertFalse(fallback)
            self.assertEqual(roots, ['assets/cafe/counter.tscn', 'assets/equipment/sink.glb', 'level.tscn'])
    def test_project_autoload_and_global_class(self):
        with tempfile.TemporaryDirectory() as path:
            root = Path(path)
            cafe = root / 'assets/cafe'
            cafe.mkdir(parents=True)
            (cafe/'logic.gd').write_text('extends Node\nconst CUP = preload("res://assets/cafe/cup.glb")')
            (cafe/'cup.glb').touch()
            (cafe/'global.gd').write_text('class_name CafeGlobal')
            (root/'project.godot').write_text('Cafe="*res://assets/cafe/logic.gd"')
            roots, fallback = make_closure(root)
            self.assertFalse(fallback)
            self.assertEqual(roots, ['assets/cafe/cup.glb', 'assets/cafe/global.gd', 'assets/cafe/logic.gd'])
    def test_real_game_catalog_stays_selective(self):
        project = Path(__file__).resolve().parents[1] / 'wecook'
        roots, fallback = make_closure(project)
        self.assertFalse(fallback, "Game export would silently include the entire asset catalog")
        for ingredient in ('bulb/F_BULB_TOMATO', 'sweep/F_SWEEP_CUCUMBER',
                           'leaf/F_LEAF_SPRING_ONION', 'bulb/F_BULB_ONION'):
            for stage in ('RAW', 'CUT'):
                self.assertIn(f'assets/ingredients/{ingredient}_{stage}.glb', roots)
    def test_unexpected_fallback_blocks_export(self):
        with tempfile.TemporaryDirectory() as path:
            project = Path(path) / 'project'
            project.mkdir()
            (project / 'app.gd').write_text('var item = "res://assets/ingredients/" + key')
            (project / 'export_presets.cfg').write_text('export_filter="all_resources"\n')
            output = Path(path) / 'should_not_exist.pck'
            result = subprocess.run([sys.executable, str(Path(__file__).with_name('export_resources.py')),
                                     '--project', str(project), '--mode', 'pack',
                                     '--export', 'Android', str(output)],
                                    capture_output=True, text=True)
            self.assertEqual(result.returncode, 2)
            self.assertIn('--full-assets intentionally', result.stderr)
            self.assertFalse(output.exists())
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
