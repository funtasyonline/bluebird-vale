"""Offline integrity checks for the delivered files. No crawl cache needed."""

from collections import Counter
import json
from pathlib import Path
import re
import unittest


HERE = Path(__file__).resolve().parent


def rows(path):
    with path.open(encoding="utf-8") as source:
        yield from map(json.loads, source)


class SnapshotTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.report = json.loads((HERE / "coverage.json").read_text(encoding="utf-8"))
        cls.pages = {p["id"]: p for path in (HERE / "data").glob("*.jsonl") for p in rows(path)}

    def test_coverage(self):
        self.assertEqual(len(self.pages), self.report["captured"])
        self.assertEqual(len(self.pages) + len(self.report["failed"]), self.report["attempted"])
        self.assertEqual(Counter(p["topic"] for p in self.pages.values()), self.report["topic_pages"])
        self.assertEqual(sum(len(p["blocks"]) for p in self.pages.values()), self.report["blocks"])
        for failure in self.report["failed"]:
            self.assertTrue(failure["linked_from"])
            for pid in failure["linked_from"]:
                self.assertIn(pid, self.pages)
            if failure["suggested_id"]:
                pid, _, anchor = failure["suggested_id"].partition("#")
                self.assertIn(pid, self.pages)
                if anchor:
                    self.assertIn(anchor, self.pages[pid]["anchors"])

    def test_page_structure(self):
        for pid, p in self.pages.items():
            self.assertEqual(self.report["root"] + pid, p["url"])
            self.assertRegex(p["sha256"], r"^[a-f0-9]{64}$")
            self.assertTrue(p["blocks"] and p["title"], pid)
            for block in p["blocks"]:
                self.assertTrue(isinstance(block, str) or all(isinstance(c, str) for c in block), pid)
                self.assertTrue(any(block), pid)
            for start, end in p.get("tables", []):
                self.assertTrue(0 <= start <= end < len(p["blocks"]), pid)
            for key in p.get("contexts", {}):
                self.assertTrue(0 <= int(key) < len(p["blocks"]), pid)

    def test_indexes_point_to_the_source_rows(self):
        for name, total in self.report["index_rows"].items():
            keys = set()
            for r in rows(HERE / "index" / (name + ".jsonl")):
                p = self.pages[r["id"]]
                self.assertEqual((p["url"], p["topic"]), (r["url"], name))
                start = r["block"]
                self.assertTrue(0 <= start <= r.get("end_block", start) < len(p["blocks"]))
                self.assertNotIn((p["id"], start), keys)
                keys.add((p["id"], start))
                row = p["blocks"][start]
                text = row if isinstance(row, str) else " ".join(row)
                self.assertTrue(r["name"] and r["name"].replace(" / ", " ") in text.replace(" / ", " "), r)
            self.assertEqual(len(keys), total)

    def test_cards(self):
        slots = set()
        for p in rows(HERE / "data/cards.jsonl"):
            position, name, image = p["blocks"][0]
            page, slot = map(int, position.split("-"))
            self.assertTrue(name)
            self.assertEqual(image, f"[file {page:02}_{slot:02}]")
            slots.add((page, slot))
        self.assertEqual(slots, {(p, i) for p in range(1, 47) for i in range(1, 11)})

    def test_catalog_targets(self):
        catalog = (HERE / "catalog.md").read_text(encoding="utf-8")
        for topic, line in re.findall(r"\(data/(\w+)\.jsonl#L(\d+)\)", catalog):
            self.assertTrue(1 <= int(line) <= self.report["topic_pages"][topic])
        self.assertEqual(catalog.count("[NPCs](data/npcs.jsonl"), 54)
