#!/usr/bin/env python3
"""Rebuild options from the same paper's curated word list.

This keeps the quiz answerable: distractors are meanings of other words from
the same paper, preferably the same part of speech and section. It avoids both
the "all options are synonyms" problem and the obscure/corrupted dictionary
entries that form-similar matching produced.

Reads:  data/words_all_original.json
Writes: app/assets/words.json, data/words_all.json
"""
from __future__ import annotations

import json
import random
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "data" / "words_all.json"
OUT_APP = ROOT / "app" / "assets" / "words.json"
OUT_DATA = ROOT / "data" / "words_all.json"

CJK_RE = re.compile(r"[一-鿿]+")
STOP_CHARS = set("的地得使与和及或等了一着过为是在有无不一性化度感力者…")


def cjk_only(text: str) -> str:
    return "".join(CJK_RE.findall(text))


def bigrams(text: str) -> set[str]:
    s = cjk_only(text)
    return {s[i : i + 2] for i in range(len(s) - 1)}


def content_chars(text: str) -> set[str]:
    return set(cjk_only(text)) - STOP_CHARS


def too_similar(a: str, b: str) -> bool:
    if a.strip() == b.strip():
        return True
    if bigrams(a) & bigrams(b):
        return True
    return bool(content_chars(a) & content_chars(b))


def chars(text: str) -> set[str]:
    return set(cjk_only(text))


def pos_group(pos: str) -> str:
    p = pos.strip().lower().replace(".", "")
    if p.startswith("phr"):
        return "phr"
    if p.startswith("v"):
        return "v"
    if p.startswith("n"):
        return "n"
    if p.startswith("ad") and not p.startswith("adj"):
        return "adv"
    if p.startswith("a"):
        return "adj"
    if p.startswith("prep"):
        return "prep"
    return p


def choose(item: dict, paper_items: list[dict], global_items: list[dict]) -> list[str]:
    correct = item["correct"]
    pgroup = pos_group(item.get("pos", ""))

    def score(other: dict) -> tuple[int, int, int]:
        same_pos = 0 if pos_group(other.get("pos", "")) == pgroup else 1
        same_source = 0 if other.get("source") == item.get("source") else 1
        overlap = -len(chars(correct) & chars(other["correct"]))
        return (same_pos, same_source, overlap)

    pool = [
        other
        for other in global_items
        if other["id"] != item["id"]
        and not too_similar(correct, other["correct"])
    ]
    random.Random(item["id"] + "-pool").shuffle(pool)
    pool.sort(key=score)

    chosen: list[str] = []
    for other in pool:
        meaning = other["correct"]
        if meaning in chosen:
            continue
        if all(not too_similar(meaning, c) for c in chosen):
            chosen.append(meaning)
        if len(chosen) == 3:
            break

    if len(chosen) < 3:
        for other in paper_items:
            meaning = other["correct"]
            if other["id"] == item["id"] or meaning in chosen:
                continue
            if all(not too_similar(meaning, c) for c in chosen):
                chosen.append(meaning)
            if len(chosen) == 3:
                break

    return chosen


def main() -> None:
    data = json.loads(SRC.read_text(encoding="utf-8"))
    global_items = [item for paper in data["papers"] for item in paper["items"]]
    fallback = 0
    odd = 0
    for paper in data["papers"]:
        items = paper["items"]
        for item in items:
            distractors = choose(item, items, global_items)
            if len(distractors) < 3:
                fallback += 1
                pool = [
                    other["correct"]
                    for p in data["papers"]
                    for other in p["items"]
                    if other["id"] != item["id"]
                ]
                random.Random(item["id"] + "-fallback").shuffle(pool)
                for m in pool:
                    if len(distractors) == 3:
                        break
                    if m not in distractors and all(not too_similar(m, c) for c in distractors):
                        distractors.append(m)
            if len(distractors) != 3:
                odd += 1
                # Absolute last resort: allow a weaker similarity check.
                pool = [
                    other["correct"]
                    for p in data["papers"]
                    for other in p["items"]
                    if other["id"] != item["id"] and other["correct"] != item["correct"]
                ]
                for m in pool:
                    if len(distractors) == 3:
                        break
                    if m not in distractors:
                        distractors.append(m)
            options = [item["correct"], *distractors[:3]]
            random.Random(item["id"] + "-shuffle").shuffle(options)
            item["options"] = options
            item["answerIndex"] = options.index(item["correct"])

    OUT_APP.parent.mkdir(parents=True, exist_ok=True)
    OUT_APP.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    OUT_DATA.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    total = sum(len(p["items"]) for p in data["papers"])
    print(f"Rebuilt {total} items; {fallback} needed cross-paper fallback; {odd} weak fallback")
    print(f"Wrote {OUT_APP}")
    print(f"Wrote {OUT_DATA}")


if __name__ == "__main__":
    main()
