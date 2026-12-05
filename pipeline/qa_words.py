#!/usr/bin/env python3
"""Quick QA report for app/assets/words.json (read-only)."""
from __future__ import annotations

import json
import random
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "app" / "assets" / "words.json"


def main() -> None:
    data = json.loads(DATA.read_text(encoding="utf-8"))
    papers = data.get("papers", [])
    print(f"papers: {len(papers)}")
    print(f"items: {sum(len(p.get('items', [])) for p in papers)}")

    all_words: Counter[str] = Counter()
    for paper in papers:
        items = paper.get("items", [])
        sources = Counter(item.get("source", "?") for item in items)
        print(f"{paper.get('id')}: {len(items)} items, sources={dict(sources)}")
        for item in items:
            all_words[item.get("word", "").lower()] += 1

    print("\nMost repeated target words across papers:")
    for word, count in all_words.most_common(15):
        if count > 1:
            print(f"  {word}: {count}")

    print("\nRandom sample:")
    flat = [item for paper in papers for item in paper.get("items", [])]
    for item in random.sample(flat, min(15, len(flat))):
        print(f"  {item.get('word')} [{item.get('pos')}] -> {item.get('correct')}")
        print(f"    options={item.get('options')} answer={item.get('answerIndex')} at {item.get('location')}")


if __name__ == "__main__":
    main()
