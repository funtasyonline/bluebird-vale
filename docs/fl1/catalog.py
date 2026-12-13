"""Build the navigation and coverage report from the extracted data."""

from collections import defaultdict
import json
from pathlib import PurePosixPath
import re

from crawl import NPC, ROOT, page_id


# Cross-references for misspellings and renamed pages. Keep failed URLs intact.
ALTERNATIVES = {
    "Html_Pages/trading": "Html_Pages/tricks.php#trading",
    "Map_Pages/estwoodtimberland.php": "Map_Pages/eswoodtimberland.php",
    "Map_Pages/thundracave.php": "Map_Pages/tundracave.php",
    "Map_Pages/farming.php": "Work_Skill_Pages/farming.php",
    "Pet_Info_Pages/newpetinfo.htm": "Pet_Info_Pages/newpetinfo6.php",
    "Pet_Info_Pages/newpetinfo.php": "Pet_Info_Pages/newpetinfo6.php",
    "Pet_Info_Pages/resetcost.htm..esetcost.htm": "Pet_Info_Pages/resetcost.php",
    "Quest_Pages/wizardofozz.php": "Quest_Pages/wizardofoz.php",
}

# A few NPC finder results lack a map link and spell the name differently.
NPC_MAPS = {
    "Chamber of Doors": "chamberofdoors",
    "East of the wood with No Name": "eastwoodnoname",
    "Rainbow Suburbs": "rainbowcitysuburbs",
    "Rat Cave": "ratcave",
    "Slime Maze": "slimemaze",
    "Southren Kitty Forest": "southkittyforest",
    "The Secret Plains": "secretplains",
    "West of the wood with No Name": "westwoodnoname",
}


def coverage(topics, indexes, missing):
    pages = {p["id"]: p for group in topics.values() for p in group}
    referrers = defaultdict(set)
    images = set()
    for pid, page in pages.items():
        for _, url in page["links"]:
            if re.search(r"\.(gif|jpe?g|png)$", url, re.I):
                images.add(url)
            elif (target := page_id(url)) is not None and target not in pages:
                referrers[target].add(pid)
    failed = []
    for item in missing:
        pid = item["id"]
        path = PurePosixPath(pid)
        section = path.parent.name.removeprefix("..")
        alternative = ALTERNATIVES.get(pid, f"{section}/{path.stem}.php")
        target, _, fragment = alternative.partition("#")
        if target not in pages or (fragment and fragment not in pages[target].get("anchors", {})):
            alternative = None
        failed.append({"url": ROOT + pid, "status": item["status"],
                       "suggested_id": alternative, "linked_from": sorted(referrers[pid])})
    times = [p["fetched"] for p in pages.values()]
    return {
        "root": ROOT, "first_fetch": min(times), "last_fetch": max(times),
        "attempted": len(pages) + len(failed), "captured": len(pages),
        "blocks": sum(len(p["blocks"]) for p in pages.values()),
        "image_urls": len(images), "topic_pages": {t: len(v) for t, v in sorted(topics.items())},
        "index_rows": {t: len(v) for t, v in sorted(indexes.items())},
        "failed": failed,
    }


def map_columns(topics, paths):
    maps = {p["title"].casefold(): p["id"] for p in topics["maps"]}
    matches = defaultdict(dict)
    for p in topics["npcs"]:
        if not p["id"].startswith(NPC + "?"):
            continue
        name = p["blocks"][1][1]
        linked = [page_id(url) for _, url in p["links"] if "/Map_Pages/" in url]
        target = linked[0] if linked else maps.get(name.casefold())
        if not target and name in NPC_MAPS:
            target = "Map_Pages/" + NPC_MAPS[name] + ".php"
        if target in paths:
            matches[target]["NPCs"] = p["id"]
    for p in topics["quests"]:
        if p["id"].endswith(".php"):
            target = p["id"].replace("Quest_Pages/", "Map_Pages/")
            if target not in paths:
                target = maps.get(p["title"].removesuffix(" Quests").casefold())
            if target in paths:
                matches[target]["Quests"] = p["id"]
    return matches


def write_catalog(here, topics, indexes, missing):
    report = coverage(topics, indexes, missing)
    (here / "coverage.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8", newline="\n")
    paths = {p["id"]: f"data/{topic}.jsonl#L{i}" for topic, pages in topics.items()
             for i, p in enumerate(pages, 1)}
    matches = map_columns(topics, paths)
    out = ["# Fairyland Global page catalog", "",
           "Use the ID with `python docs/fl1/search.py --page ID`. Titles link to the local JSONL record. "
           "The [lookup guide](README.md) explains the fields and [coverage](coverage.json).", "",
           " · ".join(f"[{t}](#{t})" for t in sorted(topics)), ""]
    for topic in sorted(topics):
        group = topics[topic]
        out.extend([f"## {topic}", ""])
        if topic == "cards":
            out.extend(["Slots run from 1 through 10. Each page number links to its first record.", "",
                        "| Page | Cards in slot order |", "| --- | --- |"])
            sets = defaultdict(dict)
            for p in group:
                number, slot = map(int, p["blocks"][0][0].split("-"))
                sets[number][slot] = p
            for number, slots in sorted(sets.items()):
                names = [slots[i]["blocks"][0][1] if i in slots else "—" for i in range(1, 11)]
                start = paths[slots[min(slots)]["id"]]
                out.append(f"| [{number}]({start}) | {', '.join(names)} |")
            out.append("")
            continue
        out.extend(["| Page | ID | Blocks | Related records |", "| --- | --- | ---: | --- |"])
        for p in sorted(group, key=lambda p: re.sub(
                r"\d+", lambda m: m[0].zfill(6), p["title"].casefold())):
            pid = p["id"]
            related = " · ".join(f"[{name}]({paths[target]})"
                                 for name, target in matches.get(pid, {}).items())
            out.append(f"| [{p['title']}]({paths[pid]}) | `{pid or "''"}` | {len(p['blocks'])} | {related} |")
        out.append("")
    (here / "catalog.md").write_text("\n".join(out), encoding="utf-8", newline="\n")
