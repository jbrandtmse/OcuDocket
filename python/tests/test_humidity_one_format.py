"""Tier 1 (source text): Story 15.2 (U-128, AD-15). Formatter.Humidity is the one humidity format and rounds down; HumidityDown is only
a forwarder that ci/seams.txt keeps; no class under src/OcuDocket outside the formatter and its test calls HumidityDown; and only
Humidity asks Scaled to cut (the share, percent and money formats keep rounding half up). The tier 2 classes pin what a stored 95.6
reads on a stack; this pins the shape that keeps one place from formatting a humidity a second way, which no served text shows."""
import os
import re
import unittest

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(REPO, "src", "OcuDocket")
FORMATTER = os.path.join(SRC, "Text", "Formatter.cls")
MAY_NAME_HUMIDITY_DOWN = {os.path.join("Text", "Formatter.cls"), os.path.join("Test", "Text", "FormatterTest.cls")}


def method_body(text, name):
    """The text of one ClassMethod of the class text, from its declaration line to the next member."""
    match = re.search(r"^ClassMethod %s\b.*?\n\{\n(.*?)\n\}\n" % re.escape(name), text, re.M | re.S)
    if match is None:
        raise AssertionError("no ClassMethod " + name)
    return match.group(1)


class OneHumidityFormatTest(unittest.TestCase):
    def test_only_the_formatter_and_its_test_name_humidity_down(self):
        users = set()
        for folder, _dirs, files in os.walk(SRC):
            for name in files:
                if not name.endswith(".cls"):
                    continue
                path = os.path.join(folder, name)
                with open(path, encoding="utf-8") as handle:
                    if "HumidityDown" in handle.read():
                        users.add(os.path.relpath(path, SRC))
        self.assertEqual(users, MAY_NAME_HUMIDITY_DOWN)

    def test_humidity_cuts_and_humidity_down_only_forwards(self):
        with open(FORMATTER, encoding="utf-8") as handle:
            text = handle.read()
        self.assertEqual(method_body(text, "Humidity").strip(), 'Quit ..Scaled(text, 0, 1) _ "%"')
        self.assertEqual(method_body(text, "HumidityDown").strip(), "Quit ..Humidity(text)")

    def test_no_other_format_asks_scaled_to_cut(self):
        with open(FORMATTER, encoding="utf-8") as handle:
            text = handle.read()
        cutting = [line.strip() for line in text.splitlines() if re.search(r"\.\.Scaled\([^)]*,[^)]*,", line)]
        self.assertEqual(cutting, ['Quit ..Scaled(text, 0, 1) _ "%"'])


if __name__ == "__main__":
    unittest.main()
