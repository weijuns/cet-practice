import 'package:material_ui/material_ui.dart';

import '../models/quiz_data.dart';
import '../services/progress_store.dart';
import '../services/tts_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'result_screen.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.paper,
    required this.items,
    required this.store,
    this.retryMode = false,
  });

  final Paper paper;
  final List<WordItem> items;
  final ProgressStore store;
  final bool retryMode;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final ScrollController _scrollController = ScrollController();
  late Map<String, int> _answers;
  List<WordItem> _wrongItems = <WordItem>[];

  int _index = 0;
  int? _selectedIndex;
  int _correctCount = 0;
  bool _finishing = false;

  WordItem get _current => widget.items[_index];

  bool get _answered => _selectedIndex != null;

  bool get _isLast => _index == widget.items.length - 1;

  @override
  void initState() {
    super.initState();
    _answers = <String, int>{};
    if (widget.items.isEmpty) return;
    if (!widget.retryMode) {
      final session = widget.store.beginSession(widget.paper.id);
      _answers = Map<String, int>.from(session.answers);
      final saved = session.currentIndex;
      if (saved > 0) {
        _index = saved >= widget.items.length ? widget.items.length - 1 : saved;
      }
      _selectedIndex = _answers[_current.id];
      _recount();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _speakCurrent();
    });
  }

  @override
  void dispose() {
    TtsService.instance.stop();
    _scrollController.dispose();
    super.dispose();
  }

  void _speakCurrent() {
    if (widget.items.isEmpty) return;
    TtsService.instance.speak(_current.word, audio: _current.audio);
  }

  void _recount() {
    var correct = 0;
    final wrong = <WordItem>[];
    for (final item in widget.items) {
      final selected = _answers[item.id];
      if (selected == null) continue;
      if (selected == item.answerIndex) {
        correct++;
      } else {
        wrong.add(item);
      }
    }
    _correctCount = correct;
    _wrongItems = wrong;
  }

  void _selectOption(int optionIndex) {
    if (_answered || _finishing) return;

    final item = _current;
    final isCorrect = optionIndex == item.answerIndex;
    setState(() {
      _selectedIndex = optionIndex;
      _answers[item.id] = optionIndex;
      _recount();
    });

    if (!widget.retryMode) {
      widget.store.recordAnswer(
        paperId: widget.paper.id,
        wordId: item.id,
        answered: _answers.length,
        correct: _correctCount,
        isCorrect: isCorrect,
        selectedIndex: optionIndex,
        currentIndex: _index,
      );
    }
  }

  void _goTo(int index) {
    if (index < 0 || index >= widget.items.length || _finishing) return;
    setState(() {
      _index = index;
      _selectedIndex = _answers[_current.id];
    });
    if (!widget.retryMode) {
      widget.store.updateCurrentIndex(widget.paper.id, index);
    }
    _speakCurrent();
    _scrollToTop();
  }

  void _previous() {
    if (_index > 0) _goTo(_index - 1);
  }

  void _next() {
    if (!_answered || _finishing) return;
    if (_isLast) {
      _finish();
      return;
    }
    _goTo(_index + 1);
  }

  void _scrollToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _showQuestionMap() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return _QuestionMapSheet(
          items: widget.items,
          answers: _answers,
          currentIndex: _index,
          onSelect: (int index) {
            Navigator.of(sheetContext).pop();
            _goTo(index);
          },
        );
      },
    );
  }

  void _finish() {
    if (_finishing) return;
    _finishing = true;

    final wrongIds = _wrongItems
        .map((WordItem item) => item.id)
        .toList(growable: false);

    if (widget.retryMode) {
      widget.store.updateWrongItems(widget.paper.id, wrongIds);
    } else {
      widget.store.completeAttempt(
        paperId: widget.paper.id,
        answered: widget.items.length,
        correct: _correctCount,
        wrongIds: wrongIds,
      );
    }

    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          paper: widget.paper,
          total: widget.items.length,
          score: _correctCount,
          wrongItems: List<WordItem>.unmodifiable(_wrongItems),
          store: widget.store,
          isRetry: widget.retryMode,
        ),
      ),
    );
  }

  Future<void> _handleBack() async {
    if (_index == 0 && !_answered && _answers.isEmpty) {
      Navigator.of(context).pop();
      return;
    }

    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            '退出本次练习？',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          content: Text(
            '已答题目的进度和错题会保存在本机，下次会从第 ${_index + 1} 题继续。',
            style: const TextStyle(
              fontSize: 14,
              height: 1.6,
              color: AppColors.inkSoft,
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('继续答题'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('退出'),
            ),
          ],
        );
      },
    );

    if (shouldLeave == true && mounted) {
      if (!widget.retryMode) {
        widget.store.updateCurrentIndex(widget.paper.id, _index);
      }
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return _buildEmpty(context);
    }

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double side = constraints.maxWidth > 900 ? 32 : 20;
            return Column(
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.fromLTRB(side, 12, side, 0),
                  child: Center(
                    child: ConstrainedBox(
                      constraints:
                          const BoxConstraints(maxWidth: kMaxContentWidth),
                      child: ScreenHeader(
                        title: widget.paper.label,
                        subtitle: widget.retryMode
                            ? '错题重练 · ${widget.items.length} 题'
                            : '语境词汇练习',
                        onBack: _handleBack,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            TagPill(
                              label: '$_correctCount 分',
                              icon: Icons.stars_rounded,
                              foreground: AppColors.amber,
                              background: AppColors.amberSoft,
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              onPressed: _showQuestionMap,
                              tooltip: '题目列表',
                              icon: const Icon(
                                Icons.grid_view_rounded,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: EdgeInsets.fromLTRB(side, 20, side, 32),
                    child: Center(
                      child: ConstrainedBox(
                        constraints:
                            const BoxConstraints(maxWidth: kMaxContentWidth),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            _buildProgress(context),
                            const SizedBox(height: 18),
                            _buildQuestionCard(context),
                            const SizedBox(height: 14),
                            _buildFeedback(context),
                            const SizedBox(height: 16),
                            _buildNavigation(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildProgress(BuildContext context) {
    final double value = (_index + 1) / widget.items.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              '第 ${_index + 1} 题',
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '  /  ${widget.items.length}',
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            Text(
              '${(value * 100).round()}%',
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        LinearProgressTrack(value: value, height: 7),
      ],
    );
  }

  Widget _buildQuestionCard(BuildContext context) {
    final item = _current;
    final double wordSize = switch (item.word.length) {
      > 26 => 28,
      > 18 => 32,
      > 12 => 36,
      _ => 42,
    };

    return AppCard(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
      shadow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryMist,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Q${_index + 1}',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const Spacer(),
              TagPill(
                label: item.sourceLabel,
                icon: Icons.menu_book_rounded,
                foreground: AppColors.inkSoft,
                background: const Color(0xFFF5F7FC),
                border: const BorderSide(color: AppColors.border),
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Semantics(
            button: true,
            label: '朗读 ${item.word}',
            child: InkWell(
              onTap: _speakCurrent,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                child: Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(
                        text: item.word,
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: wordSize,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                          height: 1.25,
                        ),
                      ),
                      if (item.ipa.isNotEmpty)
                        TextSpan(
                          text: '  /${item.ipa}/',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0,
                            height: 1.4,
                          ),
                        ),
                      const WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Padding(
                          padding: EdgeInsets.only(left: 8),
                          child: Icon(
                            Icons.volume_up_rounded,
                            size: 20,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  key: const ValueKey('quiz-word'),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          if (item.pos.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Center(
              child: TagPill(
                label: item.pos,
                foreground: AppColors.primaryDeep,
                background: AppColors.primarySoft,
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              ),
            ),
          ],
          if (item.sentence.isNotEmpty) ...<Widget>[
            const SizedBox(height: 20),
            _SentenceCard(item: item, showTranslation: _answered),
          ],
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 18),
          const Text(
            '选择正确的中文释义',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < item.options.length; i++) ...<Widget>[
            _buildOption(context, i),
            if (i != item.options.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildOption(BuildContext context, int optionIndex) {
    final item = _current;
    final bool isAnswered = _answered;
    final bool isCorrect = optionIndex == item.answerIndex;
    final bool isSelected = optionIndex == _selectedIndex;

    Color background = Colors.white;
    Color borderColor = AppColors.border;
    Color letterBackground = AppColors.primaryMist;
    Color letterForeground = AppColors.primaryDeep;
    Color textColor = AppColors.inkSoft;
    IconData? trailingIcon;
    Color? trailingColor;

    if (isAnswered) {
      if (isCorrect) {
        background = AppColors.successSoft;
        borderColor = const Color(0xFF9EDCC8);
        letterBackground = AppColors.success;
        letterForeground = Colors.white;
        textColor = AppColors.ink;
        trailingIcon = Icons.check_circle_rounded;
        trailingColor = AppColors.success;
      } else if (isSelected) {
        background = AppColors.dangerSoft;
        borderColor = const Color(0xFFF0B8B8);
        letterBackground = AppColors.danger;
        letterForeground = Colors.white;
        textColor = AppColors.ink;
        trailingIcon = Icons.cancel_rounded;
        trailingColor = AppColors.danger;
      } else {
        background = const Color(0xFFFAFBFE);
        borderColor = const Color(0xFFEDF1F9);
        letterBackground = const Color(0xFFF0F3FA);
        letterForeground = AppColors.muted;
        textColor = AppColors.muted;
      }
    }

    return Semantics(
      button: true,
      selected: isSelected,
      label: '选项 ${_letterFor(optionIndex)}：${item.options[optionIndex]}',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: isAnswered ? null : () => _selectOption(optionIndex),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: <Widget>[
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: letterBackground,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      _letterFor(optionIndex),
                      style: TextStyle(
                        color: letterForeground,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        height: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.options[optionIndex],
                      style: TextStyle(
                        color: textColor,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        height: 1.45,
                      ),
                    ),
                  ),
                  if (trailingIcon != null) ...<Widget>[
                    const SizedBox(width: 8),
                    Icon(trailingIcon, size: 20, color: trailingColor),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeedback(BuildContext context) {
    if (!_answered) {
      return const SizedBox.shrink(key: ValueKey<String>('no-feedback'));
    }

    final item = _current;
    final bool isCorrect = _selectedIndex == item.answerIndex;
    final Color accent = isCorrect ? AppColors.success : AppColors.danger;
    final Color soft =
        isCorrect ? AppColors.successSoft : AppColors.dangerSoft;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      switchInCurve: Curves.easeOut,
      transitionBuilder: (Widget child, Animation<double> animation) {
        return FadeTransition(
          opacity: animation,
          child: SizeTransition(
            sizeFactor: animation,
            alignment: Alignment.topCenter,
            child: child,
          ),
        );
      },
      child: Container(
        key: ValueKey<String>('feedback-$_index'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: soft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withValues(alpha: 0.22)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  isCorrect
                      ? Icons.check_circle_rounded
                      : Icons.cancel_rounded,
                  color: accent,
                  size: 21,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        isCorrect ? '回答正确' : '回答错误',
                        style: TextStyle(
                          color: accent,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isCorrect
                            ? '释义：${item.correct}'
                            : '正确答案：${item.correct}',
                        style: const TextStyle(
                          color: AppColors.inkSoft,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (item.location.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.place_outlined,
                      size: 14,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '${item.sourceLabel} · ${item.location}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11.5,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNavigation() {
    final bool canGoBack = _index > 0;
    final bool canGoNext = _answered && !_finishing;
    return Row(
      children: <Widget>[
        if (canGoBack) ...<Widget>[
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _previous,
              icon: const Icon(Icons.arrow_back_rounded, size: 19),
              label: const Text('上一题'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          flex: 2,
          child: FilledButton.icon(
            onPressed: canGoNext ? _next : null,
            icon: Icon(
              _isLast ? Icons.done_all_rounded : Icons.arrow_forward_rounded,
              size: 19,
            ),
            label: Text(_isLast ? '查看结果' : '下一题'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: AppCard(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.inbox_outlined,
                    size: 42,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '这套试卷暂时没有题目',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('返回首页'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _letterFor(int index) {
    if (index < 26) return String.fromCharCode(65 + index);
    return '${index + 1}';
  }
}

class _QuestionMapSheet extends StatelessWidget {

  const _QuestionMapSheet({
    required this.items,
    required this.answers,
    required this.currentIndex,
    required this.onSelect,
  });

  final List<WordItem> items;
  final Map<String, int> answers;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              '题目列表',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 6),
            const Text(
              '绿色 = 答对 · 红色 = 答错 · 蓝色 = 当前题',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 11.5,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 340,
              child: GridView.builder(
                itemCount: items.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  mainAxisSpacing: 9,
                  crossAxisSpacing: 9,
                  childAspectRatio: 1.15,
                ),
                itemBuilder: (BuildContext context, int index) {
                  final item = items[index];
                  final selected = answers[item.id];
                  final isCurrent = index == currentIndex;
                  final isCorrect =
                      selected != null && selected == item.answerIndex;
                  final isWrong =
                      selected != null && selected != item.answerIndex;

                  Color background = const Color(0xFFF5F7FC);
                  Color foreground = AppColors.inkSoft;
                  Color border = AppColors.border;
                  if (isCorrect) {
                    background = AppColors.successSoft;
                    foreground = AppColors.success;
                    border = const Color(0xFFBFEAD9);
                  }
                  if (isWrong) {
                    background = AppColors.dangerSoft;
                    foreground = AppColors.danger;
                    border = const Color(0xFFF0B8B8);
                  }
                  if (isCurrent) {
                    background = AppColors.primary;
                    foreground = Colors.white;
                    border = AppColors.primary;
                  }

                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => onSelect(index),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: border),
                        ),
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            color: foreground,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SentenceCard extends StatelessWidget {
  const _SentenceCard({
    required this.item,
    required this.showTranslation,
  });

  final WordItem item;
  final bool showTranslation;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
      decoration: BoxDecoration(
        color: AppColors.primaryMist,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE0E9FF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Row(
            children: <Widget>[
              Icon(
                Icons.format_quote_rounded,
                size: 14,
                color: AppColors.primary,
              ),
              SizedBox(width: 5),
              Text(
                '原文例句',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text.rich(
            TextSpan(
              children: _sentenceSpans(item.sentence, item.word),
            ),
            style: const TextStyle(
              color: AppColors.inkSoft,
              fontSize: 13,
              height: 1.65,
            ),
          ),
          if (showTranslation && item.sentenceZh.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            const Divider(height: 1, color: Color(0xFFDCE7FF)),
            const SizedBox(height: 9),
            const Text(
              '句子翻译',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text.rich(
              TextSpan(
                children: _translationSpans(item.sentenceZh, item.correct),
              ),
              key: const ValueKey('sentence-translation'),
              style: const TextStyle(
                color: AppColors.inkSoft,
                fontSize: 12.5,
                height: 1.65,
              ),
            ),
          ],
          if (item.location.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.place_outlined,
                    size: 13,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '${item.sourceLabel} · ${item.location}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 10.5,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

List<TextSpan> _sentenceSpans(String sentence, String word) {
  final String cleaned = word.trim();
  final List<String> candidates = <String>[];
  if (cleaned.isNotEmpty) {
    candidates.add(cleaned);
    final String first = cleaned.split(RegExp(r'\s+')).first;
    if (first != cleaned) candidates.add(first);
  }

  final String lowerSentence = sentence.toLowerCase();
  for (final String candidate in candidates) {
    final int index = lowerSentence.indexOf(candidate.toLowerCase());
    if (index >= 0) {
      return <TextSpan>[
        TextSpan(text: sentence.substring(0, index)),
        TextSpan(
          text: sentence.substring(index, index + candidate.length),
          style: const TextStyle(
            color: AppColors.primaryDeep,
            fontWeight: FontWeight.w800,
          ),
        ),
        TextSpan(text: sentence.substring(index + candidate.length)),
      ];
    }
  }
  return <TextSpan>[TextSpan(text: sentence)];
}

const String _zhStopChars = '的地得了一着过为是在有无不一和与及或等使对把被而其所于中上下';

/// Highlights the Chinese equivalent of the target word inside its translation.
///
/// The translation is generated independently, so it will not always reuse the
/// exact dictionary wording. We take the longest meaningful fragment shared by
/// the item's Chinese meaning and the translated sentence.
List<TextSpan> _translationSpans(String translation, String correct) {
  if (translation.isEmpty) return <TextSpan>[TextSpan(text: translation)];

  final String cleaned = correct.replaceAll(RegExp(r'[（(][^）)]*[）)]'), '');
  final Set<String> candidates = <String>{};
  for (final String raw in cleaned.split(RegExp(r'[；;、，,/／|]'))) {
    final String segment = raw.trim();
    if (segment.isEmpty) continue;
    candidates.add(segment);
    for (final String part in segment.split('…')) {
      final String trimmed = part.trim();
      if (trimmed.isNotEmpty) candidates.add(trimmed);
    }
    final String stripped = segment.replaceAll(RegExp(r'[的地得]$'), '');
    if (stripped.isNotEmpty) candidates.add(stripped);
  }

  var bestLength = 0;
  var bestStart = -1;
  var bestText = '';
  for (final String candidate in candidates) {
    final int maxLength = candidate.length;
    for (var length = maxLength; length >= 1; length--) {
      // A single character is only safe when the candidate itself is short;
      // otherwise every translation containing "的" would light up.
      if (length == 1 && maxLength > 2) continue;
      for (var start = 0; start + length <= maxLength; start++) {
        final String fragment = candidate.substring(start, start + length);
        if (length == 1 && _zhStopChars.contains(fragment)) continue;
        final int index = translation.indexOf(fragment);
        if (index < 0) continue;
        if (length > bestLength ||
            (length == bestLength && (bestStart < 0 || index < bestStart))) {
          bestLength = length;
          bestStart = index;
          bestText = fragment;
        }
        break;
      }
    }
  }

  if (bestStart < 0 || bestText.isEmpty) {
    return <TextSpan>[TextSpan(text: translation)];
  }

  // A one-character match (e.g. "苦" in "苦味") reads better when the whole
  // two-character Chinese word is highlighted.
  if (bestText.length == 1) {
    final int end = bestStart + 1;
    if (end < translation.length &&
        _isCjk(translation[end]) &&
        !_zhStopChars.contains(translation[end])) {
      bestText = translation.substring(bestStart, end + 1);
    } else if (bestStart > 0 &&
        _isCjk(translation[bestStart - 1]) &&
        !_zhStopChars.contains(translation[bestStart - 1])) {
      bestStart -= 1;
      bestText = translation.substring(bestStart, bestStart + 2);
    }
  }

  return <TextSpan>[
    TextSpan(text: translation.substring(0, bestStart)),
    TextSpan(
      text: bestText,
      style: const TextStyle(
        color: AppColors.primaryDeep,
        fontWeight: FontWeight.w800,
      ),
    ),
    TextSpan(text: translation.substring(bestStart + bestText.length)),
  ];
}

bool _isCjk(String char) {
  final int code = char.codeUnitAt(0);
  return code >= 0x4E00 && code <= 0x9FFF;
}
