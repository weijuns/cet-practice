import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/quiz_data.dart';

/// One paper's locally persisted state.
class PaperProgress {
  const PaperProgress({
    this.answered = 0,
    this.correct = 0,
    this.wrongIds = const <String>[],
    this.bestScore = 0,
    this.completed = false,
    this.currentIndex = 0,
    this.answers = const <String, int>{},
  });

  final int answered;
  final int correct;
  final List<String> wrongIds;
  final int bestScore;
  final bool completed;

  /// Last question index the learner was on.
  final int currentIndex;

  /// wordId -> selected option index. Used to resume and review earlier items.
  final Map<String, int> answers;

  bool get hasStarted => answered > 0 || answers.isNotEmpty;

  PaperProgress copyWith({
    int? answered,
    int? correct,
    List<String>? wrongIds,
    int? bestScore,
    bool? completed,
    int? currentIndex,
    Map<String, int>? answers,
  }) {
    return PaperProgress(
      answered: answered ?? this.answered,
      correct: correct ?? this.correct,
      wrongIds: wrongIds ?? this.wrongIds,
      bestScore: bestScore ?? this.bestScore,
      completed: completed ?? this.completed,
      currentIndex: currentIndex ?? this.currentIndex,
      answers: answers ?? this.answers,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'answered': answered,
      'correct': correct,
      'wrongIds': wrongIds,
      'bestScore': bestScore,
      'completed': completed,
      'currentIndex': currentIndex,
      'answers': answers,
    };
  }

  factory PaperProgress.fromJson(Map<String, dynamic> json) {
    final rawWrongIds = json['wrongIds'];
    final wrongIds = rawWrongIds is List
        ? rawWrongIds.whereType<String>().toList(growable: false)
        : const <String>[];

    final answers = <String, int>{};
    final rawAnswers = json['answers'];
    if (rawAnswers is Map) {
      for (final entry in rawAnswers.entries) {
        if (entry.key is String && entry.value is num) {
          answers[entry.key as String] = (entry.value as num).toInt();
        }
      }
    }

    return PaperProgress(
      answered: _nonNegativeInt(json['answered']),
      correct: _nonNegativeInt(json['correct']),
      wrongIds: wrongIds,
      bestScore: _nonNegativeInt(json['bestScore']),
      completed: json['completed'] is bool ? json['completed'] as bool : false,
      currentIndex: _nonNegativeInt(json['currentIndex']),
      answers: Map<String, int>.unmodifiable(answers),
    );
  }

  static int _nonNegativeInt(dynamic value) {
    if (value is num) {
      final intValue = value.toInt();
      return intValue < 0 ? 0 : intValue;
    }
    return 0;
  }
}

/// Loads and saves progress through shared_preferences.
///
/// The store is a [ChangeNotifier] so screens can rebuild immediately after a
/// question is answered. Writes are chained to avoid out-of-order snapshots.
class ProgressStore extends ChangeNotifier {
  static const String storageKey = 'cet4_quiz_progress_v1';

  final Map<String, PaperProgress> _progress = <String, PaperProgress>{};
  SharedPreferences? _preferences;
  Future<void> _writeQueue = Future<void>.value();
  bool _loaded = false;

  bool get isLoaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;
    try {
      _preferences = await SharedPreferences.getInstance();
      final raw = _preferences?.getString(storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            if (entry.key is String && entry.value is Map) {
              _progress[entry.key as String] = PaperProgress.fromJson(
                Map<String, dynamic>.from(entry.value as Map),
              );
            }
          }
        }
      }
    } catch (_) {
      // Corrupt or unavailable local storage should never block the quiz.
      _progress.clear();
    }
    _loaded = true;
    notifyListeners();
  }

  PaperProgress progressFor(String paperId) {
    return _progress[paperId] ?? const PaperProgress();
  }

  /// Starts a new attempt, or resumes an unfinished one.
  ///
  /// A completed paper starts fresh. An unfinished paper with answers resumes
  /// at [PaperProgress.currentIndex] so leaving the quiz never loses work.
  PaperProgress beginSession(String paperId) {
    final previous = progressFor(paperId);
    if (previous.completed || previous.answers.isEmpty) {
      const fresh = PaperProgress();
      _progress[paperId] = fresh;
      _commit();
      return fresh;
    }
    return previous;
  }

  List<WordItem> wrongItemsFor(Paper paper) {
    final wrongIds = progressFor(paper.id).wrongIds.toSet();
    return paper.items
        .where((item) => wrongIds.contains(item.id))
        .toList(growable: false);
  }

  int get totalWrong {
    return _progress.values.fold<int>(
      0,
      (total, progress) => total + progress.wrongIds.length,
    );
  }

  int get totalAnswered {
    return _progress.values.fold<int>(
      0,
      (total, progress) => total + progress.answered,
    );
  }

  /// Records each answer so progress survives an interrupted run.
  void recordAnswer({
    required String paperId,
    required String wordId,
    required int answered,
    required int correct,
    required bool isCorrect,
    required int selectedIndex,
    required int currentIndex,
  }) {
    final previous = progressFor(paperId);
    final answers = Map<String, int>.from(previous.answers);
    answers[wordId] = selectedIndex;

    final wrongIds = List<String>.from(previous.wrongIds);
    if (isCorrect) {
      wrongIds.remove(wordId);
    } else if (!wrongIds.contains(wordId)) {
      wrongIds.add(wordId);
    }

    _progress[paperId] = previous.copyWith(
      answered: answered,
      correct: correct,
      wrongIds: wrongIds,
      completed: false,
      currentIndex: currentIndex,
      answers: Map<String, int>.unmodifiable(answers),
    );
    _commit();
  }

  /// Saves the current question so re-entering resumes at the same place.
  void updateCurrentIndex(String paperId, int index) {
    final previous = progressFor(paperId);
    if (previous.currentIndex == index) return;
    _progress[paperId] = previous.copyWith(currentIndex: index);
    _commit();
  }

  void completeAttempt({
    required String paperId,
    required int answered,
    required int correct,
    required List<String> wrongIds,
  }) {
    final previous = progressFor(paperId);
    final bestScore = correct > previous.bestScore
        ? correct
        : previous.bestScore;
    _progress[paperId] = PaperProgress(
      answered: answered,
      correct: correct,
      wrongIds: List<String>.unmodifiable(wrongIds),
      bestScore: bestScore,
      completed: true,
      currentIndex: previous.currentIndex,
      answers: previous.answers,
    );
    _commit();
  }

  /// Used after a wrong-answer-only retry. Full-paper progress is untouched.
  void updateWrongItems(String paperId, List<String> wrongIds) {
    _progress[paperId] = progressFor(paperId).copyWith(
      wrongIds: List<String>.unmodifiable(wrongIds),
    );
    _commit();
  }

  void _commit() {
    notifyListeners();
    final snapshot = <String, dynamic>{
      for (final entry in _progress.entries)
        entry.key: entry.value.toJson(),
    };
    final encoded = jsonEncode(snapshot);

    _writeQueue = _writeQueue.then((_) async {
      try {
        await _preferences?.setString(storageKey, encoded);
      } catch (_) {
        // Persistence failures are non-fatal; in-memory progress still works.
      }
    });
  }
}
