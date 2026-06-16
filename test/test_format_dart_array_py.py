import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


ROOT_DIR = Path(__file__).resolve().parent.parent
SCRIPT_PATH = ROOT_DIR / "format_dart_array.py"


class FormatDartArrayPythonCliTest(unittest.TestCase):
    def test_formats_every_dart_file_when_given_a_directory_path(self):
        with tempfile.TemporaryDirectory(prefix="format-dart-array-py-") as temp_dir:
            input_dir = Path(temp_dir) / "inputs"
            input_dir.mkdir()

            first_file = input_dir / "first.dart"
            second_file = input_dir / "second.dart"
            ignored_file = input_dir / "notes.txt"

            first_file.write_text("const values = ['a', \"b\"];\n", encoding="utf-8")
            second_file.write_text(
                "final names = [\n  'gaṇeśa',\n\"śiva\"\n];\n",
                encoding="utf-8",
            )
            ignored_file.write_text("['leave me alone']\n", encoding="utf-8")

            result = subprocess.run(
                [sys.executable, str(SCRIPT_PATH), os.fspath(input_dir)],
                cwd=ROOT_DIR,
                capture_output=True,
                text=True,
            )

            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(
                first_file.read_text(encoding="utf-8"),
                "const values = [\n  'a',\n  \"b\",\n];\n",
            )
            self.assertEqual(
                second_file.read_text(encoding="utf-8"),
                "final names = [\n  'gaṇeśa',\n  \"śiva\",\n];\n",
            )
            self.assertEqual(
                ignored_file.read_text(encoding="utf-8"),
                "['leave me alone']\n",
            )


if __name__ == "__main__":
    unittest.main()
