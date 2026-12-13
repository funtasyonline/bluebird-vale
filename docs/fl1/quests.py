"""Point into the original walkthroughs without reproducing or inferring steps."""

import re


def _text(row):
    return " ".join((row if isinstance(row, str) else " ".join(row)).split())


def _story(blocks, start, end):
    # Most quest tables begin with a title and two labelled rows, in either order.
    fields = {}
    for row in blocks[start + 1:start + 3]:
        if not isinstance(row, list) or len(row) != 2:
            return
        label = row[0].strip().lower().rstrip(":").strip()
        if label in ("requirement", "requirements", "requirment"):
            fields["requirements"] = row[1]
        if label in ("reward", "rewards"):
            fields["rewards"] = row[1]
    if len(fields) == 2:
        return dict(name=_text(blocks[start]), block=start, end_block=end, **fields)


def _classes(blocks, start, end):
    # Class pages may combine several walkthroughs in a table. The first
    # paragraphs sometimes describe the spell before giving the requirements.
    titles = []
    for i in range(start, end):
        name = _text(blocks[i])
        if not re.fullmatch(r"[A-Z][A-Za-z '’]{1,39}", name):
            continue
        if i == start or re.match(r"Requirements?\s*:", _text(blocks[i + 1]), re.I):
            titles.append(i)
    for i, stop in zip(titles, titles[1:] + [end + 1]):
        intro = " ".join(map(_text, blocks[i + 1:min(i + 8, stop)])).replace(" / ", " ")
        match = re.search(
            r"Requirements?\s*:\s*(.{1,200}?)\s+(?=-?Rewards?:|Location:|Procedure\b|1\. |There are\b)",
            intro, re.I,
        )
        if match:
            reward = re.search(r"Rewards?:\s*(.{1,200}?)\s+-?Details?:", intro, re.I)
            yield dict(name=_text(blocks[i]), requirements=match[1],
                       rewards=reward[1] if reward else "", block=i, end_block=stop - 1)


def quest_index(page: dict) -> list[dict]:
    """Return named quests with explicit metadata and inclusive block ranges."""
    # Legacy .htm copies of class guides still appear as cross-links.
    if not page["id"].startswith("Quest_Pages/") or not page["id"].endswith(".php"):
        return []
    blocks = page["blocks"]
    records = {}
    for start, end in sorted(page.get("tables", [])):
        if start >= end or not _text(blocks[start]):
            continue
        story = _story(blocks, start, end) if end >= start + 2 else None
        if story:
            records.setdefault(start, story)
        elif page["id"].endswith("quest.php"):
            for entry in _classes(blocks, start, end):
                # The Beast Lord page repeats full guides in an abridged list.
                if not any(other["name"] == entry["name"] for other in records.values()):
                    records[entry["block"]] = entry
    return [records[i] for i in sorted(records)]
