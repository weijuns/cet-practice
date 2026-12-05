# Pipeline

Scripts used to derive the word-list dataset.

## Inputs

- CET-4 paper text (not committed), one `.txt` per set.
- `CET4_edited.txt` — CET-4 syllabus word list with Chinese meanings.

## Steps

1. Extract the reading block: `Part III Reading Comprehension` → `Part IV Translation`.
2. Split `Section A` (word bank), `Section B` (matching), `Section C` (two passages).
3. Tokenize, lowercase, and match against the CET-4 word list.
4. Score candidates by exam frequency, section, phrase value, and difficulty.
5. Manually review to 50 items per paper (reading + translation-theme words).
6. Build four Chinese options: one correct meaning, three near-synonym/confusable meanings.
7. Validate with `merge_words.py` and write `app/assets/words.json`.

## Merge

```bash
python3 pipeline/merge_words.py
```

The merge script validates:

- 18 papers, exactly 50 items each
- 4 unique options per item
- `answerIndex` in range and matching `correct`
- no duplicate target word within a paper

## Copyright

Do not commit downloaded papers, passages, or listening scripts.
The pipeline output is word-list data only.
