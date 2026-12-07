import 'package:cet4_word_quiz/models/quiz_data.dart';
import 'package:cet4_word_quiz/screens/quiz_screen.dart';
import 'package:cet4_word_quiz/services/progress_store.dart';
import 'package:cet4_word_quiz/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('selecting the correct option shows feedback and next button',
      (WidgetTester tester) async {
    const item = WordItem(
      id: 'test-1',
      word: 'novel',
      pos: 'adj.',
      correct: '新颖的；新奇的',
      options: <String>['心理的；心理学的', '新颖的；新奇的', '遗传的；世袭的', '有希望的；有前途的'],
      answerIndex: 1,
      location: 'Section B D段',
      source: 'reading',
      ipa: 'ˈnɒvl',
      sentence: 'The novel idea was welcomed by everyone.',
      sentenceZh: '这个新颖的想法受到了大家的欢迎。',
    );
    const paper = Paper(
      id: 'test-paper',
      label: '测试试卷',
      items: <WordItem>[item],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: QuizScreen(
          paper: paper,
          items: paper.items,
          store: ProgressStore(),
        ),
      ),
    );

    expect(find.text('原文例句'), findsOneWidget);

    final Text wordText = tester.widget<Text>(
      find.byKey(const ValueKey('quiz-word')),
    );
    final TextSpan wordSpan = wordText.textSpan! as TextSpan;
    expect(
      wordSpan.children!.whereType<TextSpan>().any(
            (TextSpan child) => child.text?.contains('ˈnɒvl') ?? false,
          ),
      isTrue,
    );
    await tester.tap(find.text('新颖的；新奇的'));
    await tester.pumpAndSettle();

    expect(find.text('回答正确'), findsOneWidget);
    expect(find.text('句子翻译'), findsOneWidget);
    expect(find.text('这个新颖的想法受到了大家的欢迎。'), findsOneWidget);

    final Text translation = tester.widget<Text>(
      find.byKey(const ValueKey('sentence-translation')),
    );
    final TextSpan span = translation.textSpan! as TextSpan;
    expect(
      span.children!.whereType<TextSpan>().any(
            (TextSpan child) =>
                child.text == '新颖的' &&
                child.style?.color == AppColors.primaryDeep,
          ),
      isTrue,
    );
    expect(find.text('查看结果'), findsOneWidget);
  });

  testWidgets('resumes at the saved question and can review earlier answers',
      (WidgetTester tester) async {
    const first = WordItem(
      id: 'test-a',
      word: 'alpha',
      pos: 'n.',
      correct: '甲',
      options: <String>['甲', '乙', '丙', '丁'],
      answerIndex: 0,
      location: 'Section A 第1段',
      source: 'reading',
    );
    const second = WordItem(
      id: 'test-b',
      word: 'beta',
      pos: 'n.',
      correct: 'A',
      options: <String>['A', 'B', 'C', 'D'],
      answerIndex: 0,
      location: 'Section A 第2段',
      source: 'reading',
    );
    const paper = Paper(
      id: 'test-paper-2',
      label: '恢复进度测试',
      items: <WordItem>[first, second],
    );

    final store = ProgressStore();
    store.recordAnswer(
      paperId: paper.id,
      wordId: first.id,
      answered: 1,
      correct: 1,
      isCorrect: true,
      selectedIndex: 0,
      currentIndex: 0,
    );
    store.recordAnswer(
      paperId: paper.id,
      wordId: second.id,
      answered: 2,
      correct: 1,
      isCorrect: false,
      selectedIndex: 2,
      currentIndex: 1,
    );
    store.updateCurrentIndex(paper.id, 1);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: QuizScreen(
          paper: paper,
          items: paper.items,
          store: store,
        ),
      ),
    );

    expect(find.textContaining('beta'), findsOneWidget);
    expect(find.text('回答错误'), findsOneWidget);

    await tester.ensureVisible(find.text('上一题'));
    await tester.tap(find.text('上一题'));
    await tester.pumpAndSettle();

    expect(find.textContaining('alpha'), findsOneWidget);
    expect(find.text('回答正确'), findsOneWidget);
  });
}
