/// Data models for the bundled CET-4 vocabulary data.
///
/// The JSON file is intentionally parsed at runtime so it can be replaced
/// without touching any Dart code.
class QuizData {
  const QuizData({required this.version, required this.papers});

  final int version;
  final List<Paper> papers;

  int get totalWords =>
      papers.fold<int>(0, (total, paper) => total + paper.items.length);

  factory QuizData.fromJson(Map<String, dynamic> json) {
    final rawPapers = json['papers'];
    if (rawPapers is! List) {
      throw const FormatException('words.json 缺少 papers 列表');
    }

    final papers = <Paper>[];
    for (var i = 0; i < rawPapers.length; i++) {
      final rawPaper = rawPapers[i];
      if (rawPaper is! Map) {
        throw FormatException('第 ${i + 1} 套试卷格式不正确');
      }
      papers.add(
        Paper.fromJson(
          Map<String, dynamic>.from(rawPaper),
          index: i,
        ),
      );
    }

    final rawVersion = json['version'];
    final version = rawVersion is num
        ? rawVersion.toInt()
        : int.tryParse('${rawVersion ?? ''}') ?? 1;

    return QuizData(version: version, papers: papers);
  }
}

class Paper {
  const Paper({
    required this.id,
    required this.label,
    required this.items,
  });

  final String id;
  final String label;
  final List<WordItem> items;

  factory Paper.fromJson(Map<String, dynamic> json, {required int index}) {
    final label = _requiredString(json, 'label', '第 ${index + 1} 套试卷');
    final context = '试卷「$label」';
    final id = _requiredString(json, 'id', context);
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw FormatException('$context 缺少 items 列表');
    }

    final items = <WordItem>[];
    for (var i = 0; i < rawItems.length; i++) {
      final rawItem = rawItems[i];
      if (rawItem is! Map) {
        throw FormatException('$context 的第 ${i + 1} 个词条格式不正确');
      }
      items.add(
        WordItem.fromJson(
          Map<String, dynamic>.from(rawItem),
          context: '$context 第 ${i + 1} 题',
        ),
      );
    }

    return Paper(
      id: id,
      label: label,
      items: List<WordItem>.unmodifiable(items),
    );
  }
}

class WordItem {
  const WordItem({
    required this.id,
    required this.word,
    required this.pos,
    required this.correct,
    required this.options,
    required this.answerIndex,
    required this.location,
    required this.source,
    this.ipa = '',
    this.audio = '',
    this.sentence = '',
    this.sentenceZh = '',
  });

  final String id;
  final String word;
  final String pos;
  final String correct;
  final List<String> options;
  final int answerIndex;
  final String location;
  final String source;
  final String ipa;
  final String audio;
  final String sentence;
  final String sentenceZh;

  factory WordItem.fromJson(
    Map<String, dynamic> json, {
    required String context,
  }) {
    final rawOptions = json['options'];
    if (rawOptions is! List || rawOptions.length < 2) {
      throw FormatException('$context 缺少至少两个选项');
    }

    final options = <String>[];
    for (final rawOption in rawOptions) {
      if (rawOption is! String || rawOption.trim().isEmpty) {
        throw FormatException('$context 存在无效选项');
      }
      options.add(rawOption.trim());
    }

    final rawAnswerIndex = json['answerIndex'];
    if (rawAnswerIndex is! num) {
      throw FormatException('$context 缺少 answerIndex');
    }
    final answerIndex = rawAnswerIndex.toInt();
    if (answerIndex < 0 || answerIndex >= options.length) {
      throw FormatException('$context 的 answerIndex 超出选项范围');
    }

    return WordItem(
      id: _requiredString(json, 'id', context),
      word: _requiredString(json, 'word', context),
      pos: _optionalString(json, 'pos'),
      correct: _requiredString(json, 'correct', context),
      options: List<String>.unmodifiable(options),
      answerIndex: answerIndex,
      location: _optionalString(json, 'location'),
      source: _optionalString(json, 'source'),
      ipa: _optionalString(json, 'ipa'),
      audio: _optionalString(json, 'audio'),
      sentence: _optionalString(json, 'sentence'),
      sentenceZh: _optionalString(json, 'sentenceZh'),
    );
  }

  String get sourceLabel {
    switch (source.toLowerCase()) {
      case 'reading':
        return '阅读';
      case 'listening':
        return '听力';
      case 'translation':
        return '翻译';
      case 'writing':
        return '写作';
      default:
        return source.isEmpty ? '词汇' : source;
    }
  }
}

String _requiredString(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('$context 缺少字段 $key');
  }
  return value.trim();
}

String _optionalString(Map<String, dynamic> json, String key) {
  final value = json[key];
  return value is String ? value.trim() : '';
}
