# CET 练习

A local-first CET-4 vocabulary quiz app built with Flutter.

**Live demo:** https://weijuns.github.io/cet-practice/

## Goal

- Cover the last three years of CET-4 papers: **2023.12 – 2026.06**, 3 sets per session, **18 sets**.
- Each set has **50 key words/phrases** selected from the reading sections plus the translation prompt.
- Each reading item can show the **exam sentence** where it appears, with the target word highlighted, plus a Chinese translation after answering.
- Quiz format: one English word/phrase + **four Chinese options**; three are near-synonym/confusable translations, one is correct.
- IPA is shown next to each word. Pronunciation uses a uniform UK-English voice
  from Youdao Dictionary, plays when a question opens, and replays on tap.
- UI: FlClash-inspired blue/white Material 3, no dynamic color.
- First target: **Flutter Web** for speed; the same codebase is macOS-ready.

## Repo layout

```
app/        Flutter app (Web first, macOS-ready)
data/       Generated word data (JSON + Markdown)
pipeline/   Scripts for extracting text and selecting words
docs/       Design notes and decisions
```

## Data format

`app/assets/words.json`:

```json
{
  "version": 1,
  "papers": [
    {
      "id": "2026-06-2",
      "label": "2026年6月第2套",
      "items": [
        {
          "id": "2026-06-2-001",
          "word": "abandon",
          "pos": "v.",
          "correct": "放弃；抛弃",
          "options": ["放弃；抛弃", "采用；采纳", "调整；适应", "申请；请求"],
          "answerIndex": 0,
          "location": "Section C Passage 1 第2段",
          "source": "reading",
          "ipa": "əˈbændən",
          "audio": "https://dict.youdao.com/dictvoice?audio=abandon&type=1",
          "sentence": "Example exam sentence containing the target word.",
          "sentenceZh": "包含该词的例句翻译。"
        }
      ]
    }
  ]
}
```

## Run

```bash
cd app
flutter pub get
flutter run -d chrome
```

For macOS later:

```bash
cd app
flutter create --platforms=macos .
flutter run -d macos
```

The `macos/` runner is not generated yet. Requires full Xcode.

## Current status

- 18 papers, 900 quiz items generated and validated.
- 732 reading items include the exam sentence, highlighted target word, Chinese
  translation, and source location.
- Every item has an IPA transcription and a pronunciation clip. Audio comes from
  Youdao Dictionary's UK voice, with two bundled spliced clips for phrases the
  endpoint rejects.
- Flutter Web release build verified (`flutter analyze`, `flutter test`, `flutter build web`).
- No spaced-repetition scheduler yet.

## Copyright

The repository ships **study data only**: target words, meanings, locations,
quiz options, single-sentence context excerpts, and pronunciation references.
It does **not** ship full CET-4 reading passages, listening scripts, or complete
papers. Pronunciation audio is provided by Youdao Dictionary for personal study;
two small spliced clips are bundled for phrases the endpoint rejects. Users
should study from legally obtained copies of the papers.

## License

Code: MIT. Data: for personal study; sources and licenses are documented in `data/`.
