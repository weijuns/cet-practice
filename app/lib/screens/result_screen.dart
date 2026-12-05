import 'package:material_ui/material_ui.dart';

import '../models/quiz_data.dart';
import '../services/progress_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'quiz_screen.dart';
import 'wrong_review_screen.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.paper,
    required this.total,
    required this.score,
    required this.wrongItems,
    required this.store,
    required this.isRetry,
  });

  final Paper paper;
  final int total;
  final int score;
  final List<WordItem> wrongItems;
  final ProgressStore store;
  final bool isRetry;

  double get _ratio => total == 0 ? 0 : score / total;

  int get _percentage => (_ratio * 100).round();

  void _retryWrong(BuildContext context) {
    if (wrongItems.isEmpty) return;
    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(
        builder: (_) => QuizScreen(
          paper: paper,
          items: wrongItems,
          store: store,
          retryMode: true,
        ),
      ),
    );
  }

  void _openWrongReview(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => WrongReviewScreen(paper: paper, store: store),
      ),
    );
  }

  void _goHome(BuildContext context) {
    Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: PageScroll(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildHeader(context),
              const SizedBox(height: 22),
              _buildScoreCard(context),
              const SizedBox(height: 16),
              _buildStats(context),
              const SizedBox(height: 16),
              if (wrongItems.isEmpty)
                _buildPerfectNote(context)
              else
                _buildWrongNote(context),
              const SizedBox(height: 20),
              _buildActions(context),
              const SizedBox(height: 24),
              Text(
                isRetry
                    ? '答对的错题已从错题本中移除'
                    : '答错的题目已自动收录到错题本',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11.5,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: <Widget>[
        const BrandMark(size: 44),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                '练习结果',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                paper.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11.5,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () => _goHome(context),
          tooltip: '返回首页',
          icon: const Icon(Icons.home_outlined, size: 21),
        ),
      ],
    );
  }

  Widget _buildScoreCard(BuildContext context) {
    final String headline = _headlineFor(_ratio);
    final String description = isRetry
        ? '错题重练完成，本次答对 $score / $total 题。'
        : '本次答对 $score 题，共 $total 题。';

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
            right: -58,
            top: -64,
            child: _ScoreOrb(size: 190, opacity: 0.10),
          ),
          const Positioned(
            left: -45,
            bottom: -80,
            child: _ScoreOrb(size: 160, opacity: 0.07),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 26),
            child: Column(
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
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            isRetry
                                ? Icons.replay_rounded
                                : Icons.auto_awesome_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isRetry ? '错题重练' : '本次练习',
                            style: const TextStyle(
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
                    Text(
                      '正确率 $_percentage%',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.76),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: 138,
                  height: 138,
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      Positioned.fill(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0, end: _ratio),
                          duration: const Duration(milliseconds: 700),
                          curve: Curves.easeOutCubic,
                          builder: (
                            BuildContext context,
                            double value,
                            Widget? child,
                          ) {
                            return CircularProgressIndicator(
                              value: value,
                              strokeWidth: 10,
                              strokeCap: StrokeCap.round,
                              color: Colors.white,
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.16),
                            );
                          },
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            '$score',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 47,
                              fontWeight: FontWeight.w800,
                              height: 1,
                              letterSpacing: -1.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '/ $total',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.68),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  headline,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.76),
                    fontSize: 12.5,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      child: Row(
        children: <Widget>[
          _ResultStat(
            label: '答对',
            value: '$score',
            color: AppColors.success,
          ),
          _statDivider(),
          _ResultStat(
            label: '答错',
            value: '${wrongItems.length}',
            color: AppColors.danger,
          ),
          _statDivider(),
          _ResultStat(
            label: '正确率',
            value: '$_percentage%',
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }

  Widget _statDivider() {
    return Container(
      width: 1,
      height: 34,
      color: AppColors.border,
    );
  }

  Widget _buildWrongNote(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.amberSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF3E1BC)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(
            Icons.lightbulb_outline_rounded,
            color: AppColors.amber,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isRetry
                  ? '还有 ${wrongItems.length} 道题需要巩固，再练一次会更稳。'
                  : '有 ${wrongItems.length} 道题需要巩固，错题解析已为你整理好。',
              style: const TextStyle(
                color: AppColors.inkSoft,
                fontSize: 12.5,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerfectNote(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.successSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFBFEAD9)),
      ),
      child: const Row(
        children: <Widget>[
          Icon(
            Icons.verified_rounded,
            color: AppColors.success,
            size: 20,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              '这一组没有错题，词汇掌握得很扎实。',
              style: TextStyle(
                color: AppColors.inkSoft,
                fontSize: 12.5,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (wrongItems.isNotEmpty) ...<Widget>[
          FilledButton.icon(
            onPressed: () => _retryWrong(context),
            icon: const Icon(Icons.replay_rounded, size: 19),
            label: Text('错题重练 (${wrongItems.length})'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _openWrongReview(context),
            icon: const Icon(Icons.menu_book_outlined, size: 18),
            label: const Text('查看错题解析'),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => _goHome(context),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryMist,
                foregroundColor: AppColors.primaryDeep,
                elevation: 0,
              ),
              child: const Text('返回首页'),
            ),
          ),
        ] else ...<Widget>[
          FilledButton.icon(
            onPressed: () => _goHome(context),
            icon: const Icon(Icons.home_rounded, size: 19),
            label: const Text('返回首页'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _openWrongReview(context),
            icon: const Icon(Icons.menu_book_outlined, size: 18),
            label: const Text('打开错题本'),
          ),
        ],
      ],
    );
  }

  String _headlineFor(double ratio) {
    if (ratio >= 1) {
      return isRetry ? '错题清零！' : '全部答对！';
    }
    if (ratio >= 0.8) {
      return isRetry ? '巩固得不错' : '表现出色';
    }
    if (ratio >= 0.6) {
      return '稳步提升';
    }
    return '继续积累';
  }
}

class _ResultStat extends StatelessWidget {
  const _ResultStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: <Widget>[
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.2,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreOrb extends StatelessWidget {
  const _ScoreOrb({required this.size, required this.opacity});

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
