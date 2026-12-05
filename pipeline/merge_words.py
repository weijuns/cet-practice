#!/usr/bin/env python3
"""Merge and validate the two generated CET-4 word datasets.

Usage:
    python3 pipeline/merge_words.py

Reads:
    data/words_2023_2024.json
    data/words_2025_2026.json

Writes:
    app/assets/words.json
    data/words_all.md
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PARTS = [
    ROOT / "data" / "words_2023_2024.json",
    ROOT / "data" / "words_2025_2026.json",
]
OUT_JSON = ROOT / "app" / "assets" / "words.json"
OUT_MD = ROOT / "data" / "words_all.md"


def fail(msg: str) -> None:
    print(f"ERROR: {msg}", file=sys.stderr)
    raise SystemExit(1)


def validate_paper(paper: dict, seen_papers: set[str]) -> None:
    pid = paper.get("id")
    if not pid:
        fail("paper missing id")
    if pid in seen_papers:
        fail(f"duplicate paper id: {pid}")
    seen_papers.add(pid)

    items = paper.get("items")
    if not isinstance(items, list) or len(items) != 50:
        fail(f"{pid}: expected 50 items, got {len(items) if isinstance(items, list) else 'non-list'}")

    seen_words: set[str] = set()
    for index, item in enumerate(items):
        where = f"{pid} item {index + 1}"
        for key in ("id", "word", "pos", "correct", "options", "answerIndex", "location", "source"):
            if key not in item:
                fail(f"{where}: missing {key}")
        word = str(item["word"]).strip().lower()
        if not word:
            fail(f"{where}: empty word")
        if word in seen_words:
            fail(f"{where}: duplicate word {word}")
        seen_words.add(word)

        options = item["options"]
        if not isinstance(options, list) or len(options) != 4:
            fail(f"{where}: expected 4 options")
        if len({str(o).strip() for o in options}) != 4:
            fail(f"{where}: duplicate options")
        answer = item["answerIndex"]
        if not isinstance(answer, int) or not 0 <= answer <= 3:
            fail(f"{where}: bad answerIndex {answer!r}")
        if options[answer] != item["correct"]:
            fail(f"{where}: correct does not match options[answerIndex]")


def main() -> None:
    papers: list[dict] = []
    seen_papers: set[str] = set()
    for path in PARTS:
        if not path.exists():
            fail(f"missing input: {path}")
        data = json.loads(path.read_text(encoding="utf-8"))
        if data.get("version") != 1:
            fail(f"{path}: unexpected version")
        for paper in data.get("papers", []):
            validate_paper(paper, seen_papers)
            papers.append(paper)

    if len(papers) != 18:
        fail(f"expected 18 papers, got {len(papers)}")

    papers.sort(key=lambda p: p["id"])
    merged = {"version": 1, "papers": papers}
    OUT_JSON.parent.mkdir(parents=True, exist_ok=True)
    OUT_JSON.write_text(json.dumps(merged, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    lines = ["# CET-4 Key Words (18 sets)", ""]
    for paper in papers:
        lines.append(f"## {paper['label']} (`{paper['id']}`)")
        lines.append("")
        lines.append("| 单词 | 词性 | 正确释义 | 位置 |")
        lines.append("|---|---|---|---|")
        for item in paper["items"]:
            word = str(item["word"]).replace("|", "\\|")
            pos = str(item["pos"]).replace("|", "\\|")
            correct = str(item["correct"]).replace("|", "\\|")
            location = str(item["location"]).replace("|", "\\|")
            lines.append(f"| **{word}** | {pos} | {correct} | {location} |")
        lines.append("")
    OUT_MD.write_text("\n".join(lines), encoding="utf-8")

    total = sum(len(p["items"]) for p in papers)
    print(f"OK: {len(papers)} papers, {total} items")
    print(f"Wrote {OUT_JSON}")
    print(f"Wrote {OUT_MD}")


if __name__ == "__main__":
    main()
