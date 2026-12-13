"""Look up Fairyland Global pages and individual text blocks or table rows offline."""

import argparse
from contextlib import closing
import json
from pathlib import Path
import re
import sqlite3
import sys


HERE = Path(__file__).resolve().parent
DATA = HERE / "data"
CACHE = HERE.parents[1] / "build" / "fl1" / "search.sqlite3"
VERSION = 2


def render(block):
    return block if isinstance(block, str) else " | ".join(block)


def row_label(block):
    # Some item tables begin with an icon and split names over several lines.
    if isinstance(block, list):
        for cell in block:
            if cell and not cell.startswith(("[image ", "[file ")):
                return cell.split(" (", 1)[0].replace(" / ", " ").lower()
    return ""


def index_page(db, line):
    page = json.loads(line)
    key, title, blocks = page["id"], page["title"], page["blocks"]
    db.execute("INSERT INTO pages VALUES (?, ?, ?, ?, ?, ?)",
               (key, title, page["topic"], page["url"], len(blocks), line))
    # The site calls recipe ingredients "Materials". Keep this alias in the
    # search index only. A title hit still returns the actual page title.
    heading = title
    if page["topic"] == "work" and any(
        "Materials" in row if isinstance(row, list) else row == "Materials" for row in blocks
    ):
        heading += " recipes"
    contexts = page.get("contexts", {})
    # Repeat the title with each row so "Gion blacksmith" can match a
    # blacksmith row on the Gion page. A title gets a hit of its own.
    db.execute("INSERT INTO hits VALUES (?, ?, NULL, ?, NULL, '')", (heading, heading, key))
    db.executemany("INSERT INTO hits VALUES (?, ?, ?, ?, ?, ?)",
                   ((heading, render(block), contexts.get(str(i)), key, i, row_label(block))
                    for i, block in enumerate(blocks)))


def refresh(db, directory):
    paths = sorted(directory.glob("*.jsonl"))
    if not paths:
        raise ValueError(f"No topic files found in {directory}")
    files = [(p.name, p.stat().st_size, p.stat().st_mtime_ns) for p in paths]
    stamp = json.dumps([VERSION, files])
    db.execute("CREATE TABLE IF NOT EXISTS snapshot (stamp TEXT)")
    check = "SELECT 1 FROM snapshot WHERE stamp = ?"
    if db.execute(check, (stamp,)).fetchone():
        return
    # Concurrent first searches share one build. Roll back on malformed data.
    with db:
        db.execute("BEGIN IMMEDIATE")
        if db.execute(check, (stamp,)).fetchone():
            return
        db.execute("DROP TABLE IF EXISTS hits")
        db.execute("DROP TABLE IF EXISTS pages")
        db.execute("""CREATE TABLE pages (
            id TEXT PRIMARY KEY, title TEXT, topic TEXT, url TEXT,
            blocks INTEGER, raw TEXT)""")
        db.execute("""CREATE VIRTUAL TABLE hits USING fts5(
            heading, body, context, page_id UNINDEXED, block UNINDEXED, label UNINDEXED,
            tokenize = 'unicode61 remove_diacritics 2')""")
        for path in paths:
            with path.open(encoding="utf-8") as source:
                for number, line in enumerate(source, 1):
                    if line.strip():
                        try:
                            index_page(db, line)
                        except (ValueError, KeyError, TypeError, sqlite3.IntegrityError) as exc:
                            raise ValueError(f"{path}:{number} {exc}") from exc
        db.execute("DELETE FROM snapshot")
        db.execute("INSERT INTO snapshot VALUES (?)", (stamp,))


def lookup(db, args):
    if args.topics:
        rows = db.execute("""SELECT topic, COUNT(*) AS pages, SUM(blocks) AS blocks
                             FROM pages GROUP BY topic ORDER BY topic""")
        return {"topics": [dict(row) for row in rows]}

    start, end = args.offset, args.offset + args.limit
    if not args.words and args.page is not None:
        row = db.execute("SELECT raw FROM pages WHERE id = ?", (args.page,)).fetchone()
        if not row:
            raise ValueError(f"Unknown page ID {args.page!r}. IDs are case sensitive.")
        page = json.loads(row["raw"])
        field = "links" if args.links else "blocks"
        data = page[field]
        meta = {k: page[k] for k in ("id", "title", "topic", "url")}
        return {**meta, field: data[start:end], "offset": start, "total": len(data),
                "next_offset": end if end < len(data) else None}

    if not args.words:
        rows = db.execute("""
            SELECT id, title, topic, url, NULL AS block, title AS snippet
            FROM pages WHERE topic = ? COLLATE NOCASE
            ORDER BY title COLLATE NOCASE, id LIMIT ? OFFSET ?""",
            (args.topic, args.limit + 1, start)).fetchall()
        return paginate(rows, args)

    # Treat input as words, never as an FTS expression. Match prefixes for
    # longer words, keeping small numbers such as levels and coordinates exact.
    words = re.findall(r"[^\W_]+", " ".join(args.words))
    if not words:
        raise ValueError("Search requires at least one word or number")
    terms = [f'"{word}"' + ("*" if len(word) >= 3 and word.isalpha() else "")
             for word in words]
    # Require a body match to avoid returning every row when a title matches.
    match = "body:(" + " OR ".join(terms) + ")"
    if len(terms) > 1:
        match += " AND " + " AND ".join(terms)
    # Prefer section-led searches ("mage fireball"), exact page names and row
    # labels (often longer stats rows) ahead of incidental mentions in prose.
    phrase = " ".join(words).lower()
    rows = db.execute("""
        SELECT id, title, topic, url, block, context,
               CASE WHEN block IS NULL THEN title ELSE snippet(hits, 1, '', '', ' … ', 34) END AS snippet
        FROM hits JOIN pages ON id = page_id
        WHERE hits MATCH :match
          AND (:topic IS NULL OR topic = :topic COLLATE NOCASE)
          AND (:page IS NULL OR id = :page)
        ORDER BY block IS NULL DESC,
                 instr(lower(coalesce(context, '')) || ' ', :first || ' ') = 1 DESC,
                 instr(' ' || :phrase || ' ', ' ' || lower(title) || ' ') > 0 DESC,
                 (lower(coalesce(:topic, '')) = 'npcs' AND instr(id, 'npc_finder.php?') > 0) DESC,
                 id IN ('Html_Pages/npc_finder.php', 'Pet_Info_Pages/newpetinfo6.php') ASC,
                 label = :phrase DESC, instr(lower(body), :phrase) = 1 DESC,
                 bm25(hits, 0.4, 1.0, 0.5), id, block
        LIMIT :count OFFSET :start""",
        {"match": match, "phrase": phrase, "first": words[0].lower(),
         "topic": args.topic, "page": args.page,
         "count": args.limit + 1, "start": start}).fetchall()
    return paginate(rows, args)


def paginate(rows, args):
    return {"results": [dict(r) for r in rows[:args.limit]], "offset": args.offset,
            "next_offset": args.offset + args.limit if len(rows) > args.limit else None}


def display(result):
    if "topics" in result:
        for t in result["topics"]:
            print(f"{t['topic']}\t{t['pages']} pages\t{t['blocks']} blocks")
        return
    if "results" in result:
        for hit in result["results"]:
            section = f" / {hit['context']}" if hit.get("context") else ""
            print(f"{hit['id']}  {hit['title']}{section}  ({hit['topic']})")
            if hit["block"] is not None:
                print(f"  [{hit['block']}] {hit['snippet']}")
            print(f"  {hit['url']}")
        if not result["results"]:
            print("No matches.")
    else:
        field = "blocks" if "blocks" in result else "links"
        print(f"{result['id']}  {result['title']}  ({result['total']} {field})")
        print(result["url"])
        for i, block in enumerate(result[field], result["offset"]):
            print(f"[{i}] {render(block)}")
    if result["next_offset"] is not None:
        print(f"More results with --offset {result['next_offset']}")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("words", nargs="*", help="require all words across a block, its title and section")
    parser.add_argument("--topics", action="store_true", help="list available topics")
    parser.add_argument("--topic", help="list pages or restrict keyword search to a single topic")
    parser.add_argument("--page", help="show a page by exact ID, or search within that page")
    parser.add_argument("--links", action="store_true", help="list links for --page ID")
    parser.add_argument("--offset", type=int, default=0, help="zero-based hit, block or link index")
    parser.add_argument("--limit", type=int, default=10, help="maximum results (default 10)")
    parser.add_argument("--json", action="store_true", help="emit JSON, preserving table cells on --page")
    args = parser.parse_args(argv)
    if not (args.topics or args.page is not None or args.topic or args.words):
        parser.error("provide search words, --page ID, --topic NAME or --topics")
    if args.topics and (args.words or args.page is not None or args.topic):
        parser.error("--topics lists all topics and cannot be combined with a search")
    if args.links and (args.words or args.page is None):
        parser.error("--links requires --page ID without search words")
    if args.topic and args.page is not None:
        parser.error("choose either --page or --topic")
    if args.offset < 0 or args.limit < 1:
        parser.error("--offset must be nonnegative and --limit must be positive")
    try:
        CACHE.parent.mkdir(parents=True, exist_ok=True)
        with closing(sqlite3.connect(CACHE, timeout=120)) as db:
            db.row_factory = sqlite3.Row
            refresh(db, DATA)
            result = lookup(db, args)
    except (OSError, ValueError, sqlite3.Error) as exc:
        parser.error(str(exc))
    if args.json:
        print(json.dumps(result, ensure_ascii=False))
    else:
        display(result)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
