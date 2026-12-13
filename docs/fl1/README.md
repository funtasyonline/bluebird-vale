# Fairyland Global reference

This offline collection covers the public [Fairyland Global](https://wmomusic.org/fl1/fl1global/) section of Fairyland Ironwolves, captured **December 12, 2026** in Indianapolis. Start with the [map directory](catalog.md#maps) for a location, the [full catalog](catalog.md) for a page ID, or the [coverage report](coverage.json) for a broken link.

## Search from the project root

Python 3.10+ with SQLite FTS5 is enough to search. The first query builds a local index in `build/fl1/search.sqlite3`. It refreshes automatically when the topic files change.

```powershell
python docs/fl1/search.py --topics
python docs/fl1/search.py "Gion blacksmith" --limit 5
python docs/fl1/search.py "Mud Slime" --topic pet_stats --json
python docs/fl1/search.py "Defend Gion rewards" --topic quests
python docs/fl1/search.py "Axeman Windy Axe" --topic skills
python docs/fl1/search.py "newbie sword recipe" --topic work
python docs/fl1/search.py --page Quest_Pages/gion.php --offset 1 --limit 5
python docs/fl1/search.py --page Map_Pages/gion.php --links
```

Search matches all words across a row or paragraph, its title and any section label. Alphabetic terms of three or more letters match prefixes. Quotes group shell arguments. They do not require an exact phrase. The search alias `recipe` matches work pages with a materials column.

Use `--topic maps` alone to browse titles. A hit gives the exact `id`, source URL and zero-based block number. A null block means the title matched. Read the full row with `--page ID --offset N --limit 1 --json`. Quote IDs containing `&`. Follow `next_offset` to paginate. [search.py](search.py) runs entirely offline.

## Filter named records

The five UTF-8 JSON Lines files in [index](index/) contain **3,179 records**. Each line has a `name`, source page `id`, `url` and `block`. Identical names can refer to different records. Use the pair `(id, block)` to distinguish them within this snapshot.

| File | Records | Useful fields |
| --- | ---: | --- |
| [NPCs](index/npcs.jsonl) | 883 | Map, coordinates, building and floor for all 54 finder locations |
| [Pets](index/pet_stats.jsonl) | 687 | Species, type, element, growth, level range, slots, HP, base stats, skills and locations for 593 distinct names |
| [Quests](index/quests.jsonl) | 198 | Requirements, explicit rewards and inclusive `block` to `end_block` walkthrough ranges |
| [Skills](index/skills.jsonl) | 232 | Class or temple section, name, description and available cost, learning or level fields |
| [Work](index/work.jsonl) | 1,179 | Skill, item name, level and available values for 988 production rows and 191 gathering rows |

For example, this filters the NPC index by building and returns three records. It also works on a fresh checkout without creating the search cache.

```powershell
Get-Content docs/fl1/index/npcs.jsonl -Encoding utf8 |
    ConvertFrom-Json |
    Where-Object building -eq 'Gion Blacksmith' |
    Select-Object name, map, coords, building, block, url
```

For fields with units or qualifiers, the index retains the site's strings. The pet finder uses integers for numeric stats. Empty strings preserve blank cells, including missing pet stats. Missing fields indicate a different table layout. The quest index covers named walkthroughs with explicit labels in the PHP guides. Summary lists, introductory material and older versions remain searchable in [quests](data/quests.jsonl).

## Check context and provenance

[data](data/) has one JSON object per page or result set, grouped into 12 topics. The [catalog](catalog.md) links to the exact JSONL lines. It joins maps to the finder by source links, matching names and a few spelling variants, and to area quests by page or location name. Additional quests can mention a location in their text.

- `id` is relative to the site root and case-sensitive. The landing frame has an empty ID. `url`, `fetched` (UTC) and `sha256` identify the source response before text extraction.
- `blocks` preserves reading order. Strings hold text, arrays hold table cells, and ` / ` separates line breaks within a cell. In the finder results each row represents a record. Pet tooltip explanations follow the rows.
- Optional `tables` give inclusive block ranges. `spans` maps a block to lists of cell index, source rowspan and source colspan. `anchors` maps section names to offsets. `contexts` adds the quest or skill section for search.
- `links` contains label and URL pairs. `[image …]` comes from an image title or alt text. `[file …]` is a filename hint only. The card entries keep each slot's own name and picture link, with nearby slots in the links list.

Keep sources separate when they differ. For example, [Gion's map](https://wmomusic.org/fl1/fl1global/Map_Pages/gion.php) places the Blacksmith landmark at **41,271**. The [NPC finder](https://wmomusic.org/fl1/fl1global/Html_Pages/npc_finder.php?location_select=Gion&search=1) lists the Blacksmith NPC at **40,270**. Both values are preserved. Older HTML quest pages have a legacy label. The current menu links to the PHP versions. Check [project notes](../../project.md) and project code for the prototype's actual behavior.

## Scope and gaps

The crawl followed public document links and frames within `/fl1/fl1global/`, queried every offered NPC location and followed pagination for all seven pet elements. Of **989** document URLs, **941** returned content, including 460 card pages and 125 finder results. The [coverage report](coverage.json) lists all 48 HTTP 404 responses with referring pages and a suggested local match for each. The original missing pages remain unavailable. For a fragment such as `#trading`, look up the page before the hash and use its `anchors` value.

The collection covers visible text, table data, labels and links. It references 4,459 distinct image URLs. Image pixels, text appearing only in pictures, downloadable files, off-site destinations, the separate Ironwolves2020 site and unlinked content are outside this snapshot. Shared menus appear once on `Main.php`. Site content is external research material and may contain historical claims, errors or conflicting versions. Preserve attribution to [the Ironwolves team and contributors](https://wmomusic.org/fl1/fl1global/Html_Pages/about.php) and consult the linked originals for reuse terms.

## Refresh or verify

Only maintainers rebuilding the snapshot need the [extra packages](requirements.txt). From the project root in PowerShell, run the following with Python 3.10+.

```powershell
python -m venv build/fl1/venv
$python = 'build/fl1/venv/Scripts/python.exe'
& $python -m pip install -r docs/fl1/requirements.txt
& $python -B docs/fl1/crawl.py --refresh
& $python -B docs/fl1/extract.py
& $python -B -m unittest discover -s docs/fl1
```

[crawl.py](crawl.py) reads robots.txt, paces requests and caches responses under the ignored `build/fl1/` directory. Omit `--refresh` to resume using cached responses. [extract.py](extract.py) works offline from the completed crawl and rebuilds the topic files, named indexes, catalog and coverage report. Review changed counts and failed links after a refresh. Godot ignores the docs directory.
