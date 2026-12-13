"""Extract the public NPC and pet finder result tables, preserving source order."""

import re
from urllib.parse import parse_qs, urlsplit

from lxml.html import HtmlElement


def _text(node):
    return " ".join(" ".join(node.itertext()).split())


def _cells(row):
    return [_text(cell) for cell in row.xpath("./th | ./td")]


def _npcs(doc):
    counts = doc.xpath('//div[@class="count"]')
    if not counts:
        raise ValueError("Missing NPC count")
    expected = int(_text(counts[0]).split()[0])
    if not expected:
        return [_text(counts[0])], []
    rows = counts[0].xpath("following::table[1]//tr")
    keys = ("name", "map", "coords", "building", "floor")
    if len(rows) != expected + 1 or _cells(rows[0]) != [
        "NPC Name", "Map", "Coordinations", "Building", "Floor"
    ]:
        raise ValueError(f"Expected an NPC header and {expected} entries")
    blocks = [_cells(row) for row in rows]
    records = [
        dict(zip(keys, row, strict=True), block=i)
        for i, row in enumerate(blocks[1:], start=1)
    ]
    return blocks, records


def _labels(cell, notes):
    """Keep distinct tooltip explanations once per page, after the result rows."""
    spans = cell.xpath('./span[@class="tooltip"]')
    if not spans:
        return [_text(cell)] if _text(cell) else []
    labels = []
    for span in spans:
        label = " ".join(" ".join(span.xpath("./text() | ./a//text()")).split())
        note = " ".join(span.findtext("span", "").split())
        labels.append(label)
        if note and note != label:
            notes.setdefault((label, note), None)
    return labels


_STATS = {
    "Nr. of slots": "slots", "HP": "hp", "Min level": "min_level",
    "Max level": "max_level", "Str": "str", "Dex": "dex", "Luck": "luck",
    "Con": "con", "Charm": "charm", "Int": "int", "Growth": "growth",
}


def _pets(doc, page):
    rows = doc.xpath("//form/following::table[1]//tr")
    if not rows and doc.xpath('//form/following::b[normalize-space()="No results found"]'):
        return ["No results found"], []
    if len(rows) < 7 or _cells(rows[1]) != ["", "Locations", "Skills", "Element"]:
        raise ValueError("Missing pet result table")

    # Each pet occupies four rows between the table header and pagination.
    pager = re.search(r"Page (\d+) / (\d+)", _text(rows[0]))
    body = rows[2:-1]
    if not pager or int(pager[1]) != page or len(body) % 4:
        raise ValueError(f"Unexpected layout for pet page {page}")
    if page < int(pager[2]) and len(body) != 40:
        raise ValueError(f"Incomplete pet page {page}")

    blocks, records, notes = [], [], {}
    for i in range(0, len(body), 4):
        heading, info, columns, values = body[i:i + 4]
        title = re.fullmatch(r"(.+) \(([^()]*)\) Species:\s*(.*)", _text(heading))
        if not title or _cells(columns) != list(_STATS):
            raise ValueError(f"Unexpected pet table at {_text(heading)!r}")
        _, areas, abilities, affinity = info.xpath("./td")
        locations, skills = _labels(areas, notes), _labels(abilities, notes)
        element = " ".join(affinity.xpath("./span/text()")).strip()
        element_note = " ".join(affinity.findtext("span/span", "").split())
        stats = dict(zip(_STATS.values(), _cells(values), strict=True))
        records.append({
            "block": len(blocks), "name": title[1], "type": title[2], "species": title[3],
            "element": element, "element_note": element_note,
            "locations": locations, "skills": skills,
            **{k: int(v) if v.isdecimal() else v for k, v in stats.items()},
        })
        blocks.append([
            _text(heading), f"Element {element} ({element_note})",
            "Locations " + ", ".join(locations),
            *(f"{k.replace('_', ' ')} {v}".rstrip() for k, v in stats.items()),
            "Skills " + ", ".join(skills),
        ])
    blocks.extend([label, note] for label, note in notes)
    return blocks, records


def parse_results(page_id: str, doc: HtmlElement) -> tuple[list, list[dict]]:
    """Return searchable blocks and named records referencing zero-based blocks."""
    url = urlsplit(page_id)
    if url.path.endswith("/npc_finder.php"):
        return _npcs(doc)
    if url.path.endswith("/newpetinfo6.php"):
        return _pets(doc, int(parse_qs(url.query).get("page", ["1"])[0]))
    raise ValueError(f"Unknown finder {page_id!r}")
