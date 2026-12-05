import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/quiz_data.dart';
import '../services/progress_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'quiz_screen.dart';
import 'wrong_review_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final ProgressStore _store;
  QuizData? _data;
  String? _loadError;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _store = ProgressStore();
    _bootstrap();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      await _store.load();
      final raw = await rootBundle.loadString('assets/words.json');
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const FormatException('词库根节点必须是一个 JSON 对象');
      }

      final data = QuizData.fromJson(Map<String, dynamic>.from(decoded));
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = _describeError(error);
        _loading = false;
      });
    }
  }

  String _describeError(Object error) {
    if (error is FormatException) return error.message;
    if (error is FlutterError) return error.message;
    final text = error.toString();
    return text.length > 220 ? '${text.substring(0, 220)}…' : text;
  }

  _HomeSummary _summaryFor(QuizData data) {
    var answered = 0;
    var wrong = 0;
    for (final paper in data.papers) {
      final progress = _store.progressFor(paper.id);
      answered += math.min(progress.answered, paper.items.length);
      wrong += _store.wrongItemsFor(paper).length;
    }
    return _HomeSummary(
      totalWords: data.totalWords,
      answered: answered,
      wrong: wrong,
    );
  }

  /// Newest exam session first; within one session, papers 1, 2, 3.
  List<Paper> _newestFirst(List<Paper> papers) {
    final sorted = List<Paper>.of(papers);
    sorted.sort((Paper a, Paper b) {
      final (int ay, int am, int aset) = _paperKey(a.id);
      final (int by, int bm, int bset) = _paperKey(b.id);
      final int byYear = by.compareTo(ay);
      if (byYear != 0) return byYear;
      final int byMonth = bm.compareTo(am);
      if (byMonth != 0) return byMonth;
      return aset.compareTo(bset);
    });
    return sorted;
  }

  (int, int, int) _paperKey(String id) {
    final parts = id.split('-');
    if (parts.length < 3) return (0, 0, 0);
    return (
      int.tryParse(parts[0]) ?? 0,
      int.tryParse(parts[1]) ?? 0,
      int.tryParse(parts[2]) ?? 0,
    );
  }

  Future<void> _openQuiz(Paper paper) async {
    if (paper.items.isEmpty) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => QuizScreen(
          paper: paper,
          items: paper.items,
          store: _store,
        ),
      ),
    );
  }

  Future<void> _openWrongReview(Paper paper) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => WrongReviewScreen(paper: paper, store: _store),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _store,
          builder: (BuildContext context, _) {
            if (_loading) return _buildLoading(context);
            if (_loadError != null) {
              return _buildError(context, _loadError!);
            }
            final data = _data;
            if (data == null) {
              return _buildError(context, '词库为空或尚未加载。');
            }
            return _buildHome(context, data);
          },
        ),
      ),
    );
  }

  Widget _buildHome(BuildContext context, QuizData data) {
    final summary = _summaryFor(data);
    final papers = _newestFirst(data.papers);

    return PageScroll(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildTopBar(context),
          const SizedBox(height: 24),
          _buildHero(context, summary),
          const SizedBox(height: 30),
          SectionHeading(
            title: '选择试卷',
            caption: '按套练习，进度自动保存在本机',
            trailing: TagPill(
              label: '${papers.length} 套',
              icon: Icons.layers_rounded,
              foreground: AppColors.inkSoft,
              background: Colors.white,
              border: const BorderSide(color: AppColors.border),
            ),
          ),
          const SizedBox(height: 14),
          if (papers.isEmpty)
            _buildEmptyPapers(context)
          else
            for (var i = 0; i < papers.length; i++) ...<Widget>[
              _buildPaperCard(context, papers[i]),
              if (i != papers.length - 1) const SizedBox(height: 14),
            ],
          const SizedBox(height: 26),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(Icons.lock_outline_rounded,
                  size: 13, color: AppColors.muted),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  '进度仅保存在本机 · 无需登录',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Row(
      children: <Widget>[
        const BrandMark(),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'CET4 Word Quiz',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
              ),
              const SizedBox(height: 3),
              Text(
                '四级词汇 · 阅读语境练习',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHero(BuildContext context, _HomeSummary summary) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(26),
        boxShadow: AppColors.liftedShadow,
      ),
      child: Stack(
        children: <Widget>[
          const Positioned(
            right: -56,
            top: -66,
            child: _HeroOrb(size: 196, opacity: 0.10),
          ),
          const Positioned(
            right: 62,
            bottom: -80,
            child: _HeroOrb(size: 160, opacity: 0.07),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.20),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(Icons.auto_awesome_rounded,
                              size: 13, color: Colors.white),
                          SizedBox(width: 6),
                          Text(
                            '今日词汇',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.trending_up_rounded,
                      size: 24,
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  '把词汇放进语境，\n记得更牢。',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        height: 1.38,
                        letterSpacing: -0.2,
                      ),
                ),
                const SizedBox(height: 10),
                Text(
                  '按套突破阅读高频词，错题自动收集。',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.17),
                ),
                const SizedBox(height: 17),
                Row(
                  children: <Widget>[
                    _HeroMetric(
                      value: '${summary.answered}',
                      label: '已练题',
                    ),
                    _heroDivider(),
                    _HeroMetric(
                      value: '${summary.wrong}',
                      label: '待巩固',
                    ),
                    _heroDivider(),
                    _HeroMetric(
                      value: '${summary.totalWords}',
                      label: '词库总量',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroDivider() {
    return Container(
      width: 1,
      height: 28,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      color: Colors.white.withValues(alpha: 0.16),
    );
  }

  Widget _buildPaperCard(BuildContext context, Paper paper) {
    final progress = _store.progressFor(paper.id);
    final wrongCount = _store.wrongItemsFor(paper).length;
    final total = paper.items.length;
    final answered = math.min(progress.answered, total);
    final ratio = total == 0 ? 0.0 : answered / total;

    return AppCard(
      padding: const EdgeInsets.all(22),
      shadow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primaryMist,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE0E9FF)),
                ),
                child: const Icon(
                  Icons.article_outlined,
                  color: AppColors.primary,
                  size: 23,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      paper.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            height: 1.35,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 5,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        _InlineMeta(
                          icon: Icons.translate_rounded,
                          text: '$total 个词汇',
                        ),
                        if (progress.completed)
                          const TagPill(
                            label: '已完成',
                            icon: Icons.check_rounded,
                            foreground: AppColors.success,
                            background: AppColors.successSoft,
                            padding: EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                          )
                        else if (progress.bestScore > 0)
                          _InlineMeta(
                            icon: Icons.emoji_events_outlined,
                            text: '最佳 ${progress.bestScore}',
                            color: AppColors.amber,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: <Widget>[
              Text(
                progress.completed
                    ? '已完成'
                    : (progress.hasStarted
                        ? '上次到第 ${progress.currentIndex + 1} 题'
                        : '尚未开始'),
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              Text(
                '$answered / $total',
                style: const TextStyle(
                  color: AppColors.inkSoft,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressTrack(value: ratio),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              if (wrongCount > 0)
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => _openWrongReview(paper),
                      icon: const Icon(Icons.error_outline_rounded, size: 17),
                      label: Text('错题复习 $wrongCount'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        backgroundColor: AppColors.dangerSoft,
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                )
              else
                Expanded(
                  child: Text(
                    progress.completed
                        ? '已完成，可再练一次'
                        : (progress.hasStarted
                            ? '继续第 ${progress.currentIndex + 1} 题'
                            : '完成一套只需几分钟'),
                    maxLines: 2,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11.5,
                      height: 1.4,
                    ),
                  ),
                ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: paper.items.isEmpty ? null : () => _openQuiz(paper),
                icon: const Icon(Icons.play_arrow_rounded, size: 19),
                label: Text(
                  progress.completed
                      ? '再练一次'
                      : (progress.hasStarted ? '继续' : '开始'),
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(96, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLoading(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const BrandMark(size: 64),
            const SizedBox(height: 26),
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
            const SizedBox(height: 16),
            Text(
              '正在加载词库…',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.muted,
                    fontSize: 13,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context, String error) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: AppCard(
            padding: const EdgeInsets.all(28),
            shadow: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 62,
                  height: 62,
                  decoration: const BoxDecoration(
                    color: AppColors.dangerSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.cloud_off_rounded,
                    color: AppColors.danger,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  '暂时无法加载词库',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  '请检查 assets/words.json 是否存在，以及数据格式是否正确。',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryMist,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    error,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.inkSoft,
                      fontSize: 11.5,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _bootstrap,
                    icon: const Icon(Icons.refresh_rounded, size: 19),
                    label: const Text('重新加载'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyPapers(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
      child: Column(
        children: <Widget>[
          Container(
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: AppColors.primaryMist,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inbox_outlined,
              color: AppColors.primary,
              size: 27,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '词库里还没有试卷',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            '在 assets/words.json 中添加 papers 后重新加载。',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _bootstrap,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('重新加载'),
          ),
        ],
      ),
    );
  }
}

class _HomeSummary {
  const _HomeSummary({
    required this.totalWords,
    required this.answered,
    required this.wrong,
  });

  final int totalWords;
  final int answered;
  final int wrong;
}

class _HeroOrb extends StatelessWidget {
  const _HeroOrb({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: opacity),
          width: 28,
        ),
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.1,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              fontSize: 11,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineMeta extends StatelessWidget {
  const _InlineMeta({
    required this.icon,
    required this.text,
    this.color = AppColors.muted,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            height: 1.2,
          ),
        ),
      ],
    );
  }
}
