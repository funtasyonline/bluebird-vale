"""Run with python -B -m unittest discover -s docs/fl1 -p test_search.py."""

from contextlib import redirect_stdout, redirect_stderr
import io
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

import search


class SearchTests(unittest.TestCase):
    def setUp(self):
        scratch = TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.root = Path(scratch.name)
        self.page = {"id": "Map_Pages/gion.php", "topic": "maps", "title": "Gion",
                     "url": "https://example.org/gion", "links": [["Map", "https://example.org/"]],
                     "blocks": ["Town square", ["Blacksmith", "37", "194"], "Café at 370"]}
        self.write(self.page)
        self.write({**self.page, "id": "quests.php?location=1", "title": "Quests",
                    "topic": "quests", "blocks": ["Find the blacksmith in Gion."]})

    def write(self, page):
        (self.root / (page["topic"] + ".jsonl")).write_text(
            json.dumps(page, ensure_ascii=False) + "\n", encoding="utf-8")

    def run_cli(self, *args):
        with patch.object(search, "DATA", self.root), \
                patch.object(search, "CACHE", self.root / "tmp" / "index.sqlite3"), \
                redirect_stdout(io.StringIO()) as output:
            search.main([*args, "--json"])
            return json.loads(output.getvalue())

    def test_title_hit_does_not_flood_results(self):
        found = self.run_cli("Gion")
        self.assertEqual([(h["id"], h["block"]) for h in found["results"]],
                         [("Map_Pages/gion.php", None), ("quests.php?location=1", 0)])
        self.assertEqual(self.run_cli("gion", "--limit", "1")["next_offset"], 1)
        self.assertEqual(self.run_cli("gion", "--offset", "1")["results"], found["results"][1:])

    def test_mixed_title_and_block_query_with_filter(self):
        row, = self.run_cli("gion", "black", "--topic", "Maps")["results"]
        self.assertEqual(row["block"], 1)
        self.assertEqual(row["url"], self.page["url"])
        self.assertIn("Blacksmith | 37 | 194", row["snippet"])
        self.assertEqual(len(self.run_cli("37")["results"]), 1)
        self.assertEqual(self.run_cli('"cafe" *')["results"][0]["block"], 2)

    def test_page_cells_and_links(self):
        page = self.run_cli("--page", self.page["id"], "--offset", "1", "--limit", "1")
        self.assertEqual(page["blocks"], [self.page["blocks"][1]])
        self.assertEqual(page["next_offset"], 2)
        links = self.run_cli("--page", self.page["id"], "--links")
        self.assertEqual(links["links"], self.page["links"])
        self.assertIsNone(links["next_offset"])

    def test_browse_topic_and_view_query_id(self):
        hit, = self.run_cli("--topic", "quests")["results"]
        self.assertEqual(hit["id"], "quests.php?location=1")
        self.assertEqual(self.run_cli("--page", hit["id"])["title"], "Quests")

    def test_section_and_row_lookup(self):
        self.write({**self.page, "id": "diviner.php", "topic": "skills", "title": "Diviner",
                    "blocks": ["Mage - Fireball", ["Fireball", "12", "15", "Attack spell"]],
                    "contexts": {"1": "Mage Fire"}})
        hit = self.run_cli("mage fireball")["results"][0]
        self.assertEqual((hit["block"], hit["context"]), (1, "Mage Fire"))
        self.assertEqual(self.run_cli("fireball")["results"][0]["block"], 1)
        self.assertEqual([r["block"] for r in self.run_cli("mage")["results"]], [0])

    def test_recipe_alias_is_search_only(self):
        self.write({**self.page, "id": "food.php", "topic": "work", "title": "Cooking",
                    "blocks": [["Item", "Materials"], ["[image Cooking]", "Carp / Soup", "1 x Carp"]]})
        hit, = self.run_cli("carp soup recipe")["results"]
        self.assertEqual(hit["block"], 1)
        self.assertNotIn("recipe", hit["snippet"])
        self.assertEqual(self.run_cli("recipes")["results"][0]["snippet"], "Cooking")

    def test_table_label_outranks_prose_mention(self):
        self.write({**self.page, "blocks": ["Mud Slime, Mutt", ["Mud Slime (normal)", "HP 55", "slots 2"]]})
        self.assertEqual(self.run_cli("mud slime")["results"][0]["block"], 1)

    def test_refresh_on_change_or_removal(self):
        self.assertEqual(len(self.run_cli("--topics")["topics"]), 2)
        self.write({**self.page, "blocks": ["New content"]})
        (self.root / "quests.jsonl").unlink()
        self.assertEqual(self.run_cli("blacksmith")["results"], [])
        self.assertEqual(len(self.run_cli("content")["results"]), 1)

    def test_reject_invalid_queries(self):
        for args in [("--page", "missing"), ("***",), ("word", "--limit", "0")]:
            with self.subTest(args=args), redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
                self.run_cli(*args)


if __name__ == "__main__":
    unittest.main()
