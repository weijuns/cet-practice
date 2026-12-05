import 'package:material_ui/material_ui.dart';

import '../models/quiz_data.dart';
import '../services/progress_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'quiz_screen.dart';

class WrongReviewScreen extends StatelessWidget {
  const WrongReviewScreen({
    super.key,
    required this.paper,
    required this.store,
  });

  final Paper paper;
  final ProgressStore store;

  void _startRetry(BuildContext context, List<WordItem> items) {
    if (items.isEmpty) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => QuizScreen(
          paper: paper,
          items: items,
          store: store,
          retryMode: true,
        ),
      ),
    );
  }

  void _goHome(BuildContext context) {
    Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (BuildContext context, _) {
        final items = store.wrongItemsFor(paper);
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
                            title: '错题复习',
                            subtitle: paper.label,
                            onBack: () => Navigator.of(context).pop(),
                            trailing: TagPill(
                              label: '${items.length} 题',
                              icon: Icons.error_outline_rounded,
                              foreground: items.isEmpty
                                  ? AppColors.success
                                  : AppColors.danger,
                              background: items.isEmpty
                                  ? AppColors.successSoft
                                  : AppColors.dangerSoft,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: PageScroll(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                        child: _buildContent(context, items),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          bottomNavigationBar:
              items.isEmpty ? null : _buildBottomBar(context, items),
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, List<WordItem> items) {
    if (items.isEmpty) {
      return _buildEmptyState(context);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primaryMist,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE0E9FF)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.tips_and_updates_outlined,
                  color: AppColors.primary,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '先过一遍正确释义和原文位置，再针对这些题重练，记忆会更牢。',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.inkSoft,
                        fontSize: 12.5,
                        height: 1.6,
                      ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < items.length; i++) ...<Widget>[
          _WrongItemCard(item: items[i], index: i),
          if (i != items.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 36, bottom: 24),
        child: AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
          shadow: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: AppColors.successSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: AppColors.success,
                  size: 32,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                '错题本已清空',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                '这套试卷暂时没有需要巩固的题目，继续保持。',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.muted,
                      fontSize: 13,
                    ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _goHome(context),
                  icon: const Icon(Icons.home_rounded, size: 19),
                  label: const Text('返回首页'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, List<WordItem> items) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
        decoration: BoxDecoration(
          color: AppColors.background.withValues(alpha: 0.97),
          border: const Border(
            top: BorderSide(color: AppColors.border),
          ),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _startRetry(context, items),
                icon: const Icon(Icons.replay_rounded, size: 19),
                label: Text('错题重练 (${items.length})'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WrongItemCard extends StatelessWidget {
  const _WrongItemCard({required this.item, required this.index});

  final WordItem item;
  final int index;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.dangerSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${index + 1}'.padLeft(2, '0'),
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          item.word,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            height: 1.3,
                          ),
                        ),
                        if (item.pos.isNotEmpty)
                          TagPill(
                            label: item.pos,
                            foreground: AppColors.primaryDeep,
                            background: AppColors.primarySoft,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
                      decoration: BoxDecoration(
                        color: AppColors.successSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFD5F0E5),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text(
                            '正确释义',
                            style: TextStyle(
                              color: AppColors.success,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.correct,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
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
                  item.location.isEmpty
                      ? item.sourceLabel
                      : '${item.sourceLabel} · ${item.location}',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 11.5,
                    height: 1.5,
                  ),
                ),
              ),
              TagPill(
                label: item.sourceLabel,
                foreground: AppColors.inkSoft,
                background: const Color(0xFFF5F7FC),
                border: const BorderSide(color: AppColors.border),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
