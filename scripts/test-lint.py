import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import lint


class LintPolicyTests(unittest.TestCase):
    def test_rejects_raw_color_and_disallowed_palette(self):
        self.assertTrue(lint.check_colors("MacroMajor/Today/TodayView.swift", "Text(\"hi\").foregroundStyle(.blue)"))
        self.assertTrue(lint.check_colors("MacroMajor/Today/TodayView.swift", "Color(red: 1, green: 0, blue: 0)"))
        self.assertTrue(lint.check_colors("MacroMajor/Today/TodayView.swift", "Palette.teal500"))
        self.assertEqual(lint.check_colors("MacroMajor/Dashboard/MacroRing.swift", "Palette.teal500"), [])
        self.assertEqual(lint.check_colors("MacroMajor/Today/TodayView.swift", "Colors.primary"), [])

    def test_rejects_try_bang_in_production_sources(self):
        self.assertTrue(lint.check_safety("MacroMajor/App/RootView.swift", "let x = try! load()"))
        self.assertTrue(lint.check_safety("MacroMajorKit/Sources/MacroMajorKit/Logbook.swift", "try! save()"))
        self.assertEqual(lint.check_safety("MacroMajor/Previews/Logbook+Preview.swift", "let x = try! load()"), [])

    def test_detects_bedrock_or_pin_drift(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            kit = root / lint.KIT_RESOLVED
            app = root / lint.APP_RESOLVED
            kit.parent.mkdir(parents=True)
            app.parent.mkdir(parents=True)
            kit.write_text(json.dumps({"pins": [
                {"identity": "bedrock", "state": {"revision": "abc"}},
                {"identity": "grdb.swift", "state": {"revision": "111"}},
            ]}))
            app.write_text(json.dumps({"pins": [
                {"identity": "grdb.swift", "state": {"revision": "222"}},
            ]}))
            errors = lint.check_package_pins(root)
            self.assertEqual(len(errors), 3)

    def test_validates_xcstrings_json(self):
        self.assertEqual(lint.check_strings(lint.XCSTRINGS_PATH, '{"strings": {}}'), [])
        self.assertTrue(lint.check_strings(lint.XCSTRINGS_PATH, '{bad json'))


if __name__ == "__main__":
    unittest.main()
