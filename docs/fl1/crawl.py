"""Fetch public Fairyland Global reference pages into an ignored local cache."""

import argparse
from collections import deque
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import time
from urllib.parse import parse_qsl, urldefrag, urlencode, urljoin, urlsplit
from urllib.robotparser import RobotFileParser

from lxml import html
import requests


ROOT = "https://wmomusic.org/fl1/fl1global/"
HERE = Path(__file__).resolve().parent
CACHE = HERE.parents[1] / "build" / "fl1" / "raw"
NPC = "Html_Pages/npc_finder.php"
PET = "Pet_Info_Pages/newpetinfo6.php"
AGENT = "BluebirdValeReference/1.0"


def page_id(url):
    """Limit navigation to linked documents and the two public result forms."""
    if not url.startswith(ROOT):
        return None
    parts = urlsplit(url)
    path = parts.path[len(urlsplit(ROOT).path):]
    if Path(path).suffix.lower() not in ("", ".htm", ".html", ".php"):
        return None
    if parts.query:
        if path not in (PET, NPC):
            return None
        args = dict(parse_qsl(parts.query))
        if args.get("page") == "1":
            del args["page"]
        if args:
            return path + "?" + urlencode(args)
    return path


def links(doc, base):
    for node in doc.xpath("//a[@href]|//area[@href]|//frame[@src]|//iframe[@src]"):
        ref = (node.get("href") or node.get("src") or "").strip().replace("\\", "/")
        if ref and not ref.startswith(("#", "javascript:", "mailto:")):
            url = urljoin(base, ref)
            if urlsplit(url).scheme in ("http", "https"):
                yield node, requests.utils.requote_uri(url)


def discover(pid, doc):
    if pid == NPC:
        for location in doc.xpath('//select[@name="location_select"]/option/@value'):
            if location:
                yield NPC + "?" + urlencode(dict(location_select=location, search=1))
    if pid == PET:
        for element in doc.xpath('//select[@name="Elements"]/option/@value'):
            if element and element != "0":
                yield PET + "?" + urlencode(dict(Elements=element, submit="Search"))
    for _, url in links(doc, ROOT + pid):
        target = page_id(urldefrag(url)[0])
        if target is not None:
            yield target


def cache_path(pid):
    return CACHE / (hashlib.sha256(pid.encode()).hexdigest() + ".json")


def load(pid):
    return json.loads(cache_path(pid).read_text(encoding="utf-8"))


def decode(data):
    # Legacy pages mix Windows-1252 and UTF-8 even with identical HTTP headers.
    try:
        return data.decode("utf-8-sig")
    except UnicodeDecodeError:
        return data.decode("cp1252", errors="replace")


def fetch(session, robots, pid, delay):
    url = ROOT + pid
    for attempt in range(4):
        if not robots.can_fetch(AGENT, url):
            item = {"id": pid, "status": "robots"}
            cache_path(pid).write_text(json.dumps(item), encoding="utf-8")
            return item
        time.sleep(delay)
        try:
            response = session.get(url, timeout=(8, 30), allow_redirects=False)
        except requests.RequestException as error:
            if attempt == 3:
                raise
            print("Retrying", pid, error)
            time.sleep(2 ** attempt)
            continue
        if response.status_code == 429 or response.status_code >= 500:
            if attempt < 3:
                wait = response.headers.get("Retry-After", "")
                time.sleep(int(wait) if wait.isdigit() else 5 * 2 ** attempt)
                continue
            response.raise_for_status()
        item = {"id": pid, "status": response.status_code,
                "fetched": datetime.now(timezone.utc).isoformat(timespec="seconds"),
                "sha256": hashlib.sha256(response.content).hexdigest()}
        if response.is_redirect:
            item["redirect"] = urljoin(url, response.headers["Location"])
        elif response.status_code == 200:
            if "html" not in response.headers.get("Content-Type", ""):
                raise ValueError(f"Unexpected content type for {url}")
            item["body"] = decode(response.content)
        cache_path(pid).write_text(json.dumps(item, ensure_ascii=False), encoding="utf-8")
        return item


def crawl(refresh):
    CACHE.mkdir(parents=True, exist_ok=True)
    session = requests.Session()
    session.headers.update({"User-Agent": AGENT})
    robots = RobotFileParser(urljoin(ROOT, "/robots.txt"))
    robots.read()
    delay = max(0.22, robots.crawl_delay(AGENT) or 0)
    pending = deque([""])
    seen = set(pending)
    while pending:
        pid = pending.popleft()
        if refresh or not cache_path(pid).exists():
            item = fetch(session, robots, pid, delay)
        else:
            item = load(pid)
        print(len(seen) - len(pending), "/", len(seen), item["status"], pid, flush=True)
        if "body" in item:
            targets = discover(pid, html.fromstring(item["body"]))
        elif "redirect" in item:
            targets = [page_id(item["redirect"])]
        else:
            continue
        for target in targets:
            if target is not None and target not in seen:
                pending.append(target)
                seen.add(target)
    (CACHE.parent / "pages.json").write_text(json.dumps(sorted(seen), indent=2), encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--refresh", action="store_true", help="Refetch even cached pages")
    crawl(parser.parse_args().refresh)
