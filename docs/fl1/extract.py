"""Convert the cached pages into a linked offline reference. No network I/O."""

from collections import defaultdict
import json
from pathlib import PurePosixPath
import re
from urllib.parse import parse_qs, unquote, urljoin, urlsplit

from lxml import html
from requests.utils import requote_uri

from crawl import CACHE, HERE, NPC, PET, ROOT, links, load, page_id
from catalog import write_catalog
from finders import parse_results
from quests import quest_index
from tables import skill_index, work_index


TOPICS = {
    "Map_Pages": "maps", "Quest_Pages": "quests", "Guides": "guides",
    "Work_Skill_Pages": "work", "Pet_Info_Pages": "pets", "Skill_Pages": "skills",
    "Item_Pages": "items", "Html_Pages": "general",
}
CARDS = "Item_Pages/cardcompendium/"
TITLES = {
    "Item_Pages/cardcompendium.php": "Card Compendium (text)",
    "Item_Pages/cardcompendium20.php": "Card Compendium (pictures)",
    "Item_Pages/tokenuses.php": "Token uses",
    "Html_Pages/goldburgnpcmap.php": "Goldburg NPC map",
    "Html_Pages/bluebirdnpcmap.php": "Bluebird NPC map",
    "Html_Pages/proposalnight.php": "Proposal Night",
    "Html_Pages/rainbowcitynpcmap.php": "Rainbow City NPC map",
    "Map_Pages/rainbowcitysuburbs.php": "Rainbow City Suburbs",
    "Guides/oldaxemanguide.php": "Old Axeman Guide",
    "Work_Skill_Pages/workskills.php": "Work skills and production skills",
}
# Some early articles encode Windows punctuation as C1 control characters.
C1 = {n: bytes([n]).decode("cp1252", "replace").replace("\uFFFD", f"[U+{n:04X}]")
      for n in range(128, 160)}
BREAKS = {"address", "br", "center", "div", "h1", "h2", "h3", "h4", "h5", "hr",
          "li", "option", "p", "pre", "blockquote", "dt", "dd"}


def clean(value):
    return " ".join((value or "").translate(C1).split())


def topic_for(pid):
    if pid.startswith(CARDS):
        return "cards"
    if pid.startswith(NPC) or pid == "Html_Pages/npclist.php":
        return "npcs"
    if pid.startswith(PET + "?"):
        return "pet_stats"
    return TOPICS.get(pid.split("/")[0], "site")


def image_label(img):
    # A filename hint is distinct from text supplied by a contributor.
    name = PurePosixPath(unquote(urlsplit(img.get("src", "")).path)).stem
    label = clean(img.get("title") or img.get("alt"))
    if not label or label.lower() in {
        "work skill", "workskill", "icon map", "diviner_skills", "soldier",
        "journeyman", "petskill", "title", "carpets", "pwar", "bwar",
    }:
        return f"[file {name}]" if name else ""
    return f"[image {label}]"


def caption(node):
    label = clean(" ".join(node.itertext())) or clean(node.get("alt") or node.get("title"))
    return label or " ".join(image_label(img) for img in node.iter("img"))


def references(doc, base):
    refs = [(caption(n), url) for n, url in links(doc, base)]
    for img in doc.xpath("//img[@src]"):
        url = urljoin(base, img.get("src").strip().replace("\\", "/"))
        if urlsplit(url).scheme in ("http", "https"):
            refs.append((image_label(img), requote_uri(url)))
    return list(dict.fromkeys(refs))


def text_lines(node):
    """Keep inline markup together, breaking at visible line boundaries."""
    if not isinstance(node.tag, str):
        return
    if node.tag == "img":
        yield " " + image_label(node) + " "
    elif node.tag in BREAKS:
        yield None
    yield node.text or ""
    for child in node:
        yield from text_lines(child)
        yield child.tail or ""
    if node.tag in BREAKS:
        yield None


def lines(parts):
    # Literal newlines wrap HTML source. Only markup breaks separate lines.
    joined = "".join("\n" if s is None else s.replace("\n", " ") for s in parts)
    return [line for s in joined.split("\n") if (line := clean(s))]


def read_blocks(doc):
    """Emit rows for data tables and paragraphs for surrounding layout tables."""
    blocks, tables, anchors, spans = [], [], {}, {}
    pending = []

    def flush():
        blocks.extend(lines(pending))
        pending.clear()

    def mark(node):
        if name := node.get("name") or node.get("id"):
            anchors.setdefault(name, len(blocks))

    def visit(node):
        tag = node.tag
        if not isinstance(tag, str):
            return
        if tag in BREAKS or tag in {"tr", "td", "th", "table"}:
            flush()
        if tag == "a":
            mark(node)
        if tag == "tr" and not node.xpath(".//table"):
            cells = node.xpath("./td|./th")
            if cells:
                for a in node.xpath(".//a[@name or @id]"):
                    mark(a)
                values = [lines(text_lines(cell)) for cell in cells]
                row = [" / ".join(words) for words in values]
                if len(row) == 1 and len(row[0]) > 800:
                    blocks.extend(values[0])
                elif any(row):
                    for i, cell in enumerate(cells):
                        size = [cell.get(s, "1") for s in ("rowspan", "colspan")]
                        if size != ["1", "1"]:
                            spans.setdefault(len(blocks), []).append([i, *size])
                    blocks.append(row)
                return
        start = len(blocks)
        if tag == "img":
            pending.append(" " + image_label(node) + " ")
        pending.append(node.text or "")
        for child in node:
            visit(child)
            pending.append(child.tail or "")
        if tag in BREAKS or tag in {"tr", "td", "th", "table"}:
            flush()
        if tag == "table" and len(blocks) > start:
            tables.append([start, len(blocks) - 1])

    visit(doc)
    flush()
    fields = {"blocks": blocks}
    if tables:
        fields["tables"] = sorted(tables)
    if spans:
        fields["spans"] = spans
    if anchors:
        fields["anchors"] = anchors
    return fields


def article(source):
    # Most pages have the entire shared menu in the left column. Use the
    # author's delimiter so malformed closing tags cannot swallow the article.
    body = source.split("<!-- main content goes here -->", 1)[-1]
    doc = html.document_fromstring(body.translate(C1))
    for node in doc.xpath('//div[@class="menuitem"]/ancestor::td[1]|//head|//script|//style'
                          '|//noscript|//datalist|//a[starts-with(@href,"#")]'):
        if node.tag != "a" or caption(node).lower() in {"back to top", "top", "return to top"}:
            node.drop_tree()
    return doc


def title_for(pid, doc, menu):
    if pid in TITLES:
        return TITLES[pid]
    if pid == "":
        return "Fairyland Ironwolves"
    if pid == "Main.php":
        return "Fairyland Global news and updates"
    if pid.startswith(NPC + "?"):
        return "NPCs in " + parse_qs(urlsplit(pid).query)["location_select"][0]
    if pid.startswith(PET + "?"):
        args = parse_qs(urlsplit(pid).query)
        return f"{args['Elements'][0]} pets, page {args.get('page', ['1'])[0]}"
    if pid in menu:
        return menu[pid]
    for heading in doc.xpath('//*[@class="sectiontitle"]|//h1|//font[@size="6" or @size="7"]'):
        text = clean(" ".join(heading.itertext())).rstrip(":")
        if 1 < len(text) < 90:
            return text.strip()
    return PurePosixPath(pid).stem.replace("_", " ").replace("-", " ").title()


def parse_page(item, menu):
    pid, source = item["id"], item["body"]
    url = ROOT + pid
    topic = topic_for(pid)
    doc = article(source)
    title = title_for(pid, doc, menu)
    if topic == "quests" and pid.endswith((".htm", ".html")):
        title += " (legacy HTML)"
    refs = references(doc, url)
    fields, records = {}, []
    if not pid:
        fields["blocks"] = [title, *html.fromstring(source).xpath(
            '//meta[@name="DESCRIPTION" or @name="AUTHOR" or @name="Copyrights"]/@content'),
            "Main.php"]
    elif pid.startswith((PET + "?", NPC + "?")):
        fields["blocks"], records = parse_results(pid, doc)
    elif pid.startswith(CARDS):
        # Preserve each card's own entry. Its nine neighbours recur on every
        # page in the set and remain available as labelled links.
        number = PurePosixPath(pid).stem
        name = next((label for label, href in refs if href == url), "")
        title = f"Card {number} {name}".strip()
        fields["blocks"] = [[number, name, *[label for label, href in refs if "/cards/" in href]]]
        for text in doc.xpath("//text()[not(ancestor::a)]"):
            if clean(text) and not clean(text).lower().startswith("card compendium"):
                fields["blocks"].append(clean(text))
    else:
        fields = read_blocks(doc)
    page = {"id": pid, "title": title, "topic": topic, "url": url,
            "fetched": item["fetched"], "sha256": item["sha256"], **fields, "links": refs}
    if topic == "work":
        records = list(work_index(page))
    elif topic == "skills":
        records = list(skill_index(page))
        page["contexts"] = {str(r["block"]): clean(r["section"] + " " + r.get("group", ""))
                            for r in records}
    elif topic == "quests":
        records = quest_index(page)
        if records:
            page["contexts"] = {str(i): r["name"] for r in records
                                for i in range(r["block"], r["end_block"] + 1)}
    return page, records


def write_lines(path, rows):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8", newline="\n") as stream:
        for row in rows:
            print(json.dumps(row, ensure_ascii=False, separators=(",", ":")), file=stream)


def build(ids):
    topics, indexes = defaultdict(list), defaultdict(list)
    missing = []
    nav = html.fromstring(load("Main.php")["body"])
    menu = {}
    navigation = []
    for node, url in links(nav, ROOT + "Main.php"):
        if not node.xpath('ancestor::div[@class="menuitem"]'):
            continue
        navigation.append((caption(node), url))
        target = page_id(url)
        if target and caption(node):
            menu.setdefault(target, caption(node).removeprefix("[image ").removesuffix("]"))
    # Keep numeric page and slot sequences in order, including slots 9 and 10.
    for pid in sorted(ids, key=lambda s: re.sub(r"\d+", lambda m: m[0].zfill(6), s)):
        item = load(pid)
        if "body" not in item:
            missing.append(item)
            continue
        page, records = parse_page(item, menu)
        if pid == "Main.php":
            page["links"] = navigation + page["links"]
        topic = page["topic"]
        topics[topic].append(page)
        for record in records:
            indexes[topic].append({**record, "id": pid, "url": page["url"]})
    for group, data in (("data", topics), ("index", indexes)):
        for name, rows in data.items():
            write_lines(HERE / group / f"{name}.jsonl", rows)
            print(group, name, len(rows))
    write_catalog(HERE, topics, indexes, missing)
    return topics, indexes, missing


if __name__ == "__main__":
    build(json.loads((CACHE.parent / "pages.json").read_text(encoding="utf-8")))
