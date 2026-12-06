import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/domain/quran_reading_plan.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/quran_tracker.dart';

class QuranReadingPlansPage extends StatelessWidget {
  const QuranReadingPlansPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quran reading plans'),
        actions: [
          IconButton(
            tooltip: 'Create reading plan',
            onPressed: () => _editPlan(context),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: Consumer<QuranTracker>(
        builder: (context, tracker, child) {
          if (!tracker.isInitialized) {
            return const Center(child: CircularProgressIndicator());
          }
          if (tracker.readingPlans.isEmpty) {
            return _EmptyPlans(onCreate: () => _editPlan(context));
          }
          final active = tracker.readingPlans
              .where((plan) => plan.status == QuranReadingPlanStatus.active)
              .toList();
          final paused = tracker.readingPlans
              .where((plan) => plan.status == QuranReadingPlanStatus.paused)
              .toList();
          final completed = tracker.readingPlans
              .where(
                (plan) => plan.status == QuranReadingPlanStatus.completed,
              )
              .toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
            children: [
              if (tracker.loadError != null)
                Card(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      tracker.loadError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ),
              if (active.isNotEmpty) ...[
                const _PlanSectionTitle(
                  title: 'Active',
                  description: 'Keep your current reading commitments moving.',
                ),
                for (final plan in active)
                  _ReadingPlanCard(
                    plan: plan,
                    onEdit: () => _editPlan(context, plan),
                    onRecordProgress: () => _recordProgress(context, plan),
                    onPause: () => _setPaused(context, plan, paused: true),
                    onDelete: () => _deletePlan(context, plan),
                  ),
              ],
              if (paused.isNotEmpty) ...[
                const _PlanSectionTitle(
                  title: 'Paused',
                  description: 'Resume a plan whenever you are ready.',
                ),
                for (final plan in paused)
                  _ReadingPlanCard(
                    plan: plan,
                    onEdit: () => _editPlan(context, plan),
                    onRecordProgress: () => _recordProgress(context, plan),
                    onPause: () => _setPaused(context, plan, paused: false),
                    onDelete: () => _deletePlan(context, plan),
                  ),
              ],
              if (completed.isNotEmpty) ...[
                const _PlanSectionTitle(
                  title: 'Completed',
                  description: 'A record of reading goals you have finished.',
                ),
                for (final plan in completed)
                  _ReadingPlanCard(
                    plan: plan,
                    onEdit: () => _editPlan(context, plan),
                    onRecordProgress: () {},
                    onPause: () {},
                    onDelete: () => _deletePlan(context, plan),
                  ),
              ],
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editPlan(context),
        icon: const Icon(Icons.add),
        label: const Text('New plan'),
      ),
    );
  }

  Future<void> _editPlan(
    BuildContext context, [
    QuranReadingPlan? existing,
  ]) async {
    final tracker = context.read<QuranTracker>();
    final messenger = ScaffoldMessenger.of(context);
    final formKey = GlobalKey<FormState>();
    var title = existing?.title ?? '';
    var startPage = existing?.startPage.toString() ?? '1';
    var endPage = existing?.endPage.toString() ?? '604';
    var targetDays = existing?.targetDays.toString() ?? '30';
    final canEditRange =
        existing == null || existing.currentPage == existing.startPage - 1;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(existing == null ? 'Create a reading plan' : 'Edit plan'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: title,
                  autofocus: true,
                  maxLength: 100,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Plan name'),
                  onChanged: (value) => title = value,
                  validator: (value) {
                    final trimmed = value?.trim() ?? '';
                    return trimmed.isEmpty || trimmed.length > 100
                        ? 'Enter a name of 1–100 characters.'
                        : null;
                  },
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        initialValue: startPage,
                        enabled: canEditRange,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Start page',
                        ),
                        onChanged: (value) => startPage = value,
                        validator: (value) {
                          final page = int.tryParse(value ?? '');
                          return page == null || page < 1 || page > 604
                              ? 'Use 1–604.'
                              : null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        initialValue: endPage,
                        enabled: canEditRange,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'End page'),
                        onChanged: (value) => endPage = value,
                        validator: (value) {
                          final page = int.tryParse(value ?? '');
                          final first = int.tryParse(startPage);
                          return page == null ||
                                  page < 1 ||
                                  page > 604 ||
                                  first == null ||
                                  page < first
                              ? 'Must be from the start page to 604.'
                              : null;
                        },
                      ),
                    ),
                  ],
                ),
                TextFormField(
                  initialValue: targetDays,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Target duration (days)',
                    helperText: 'Choose a realistic pace from 1 to 3,650 days.',
                  ),
                  onChanged: (value) => targetDays = value,
                  validator: (value) {
                    final days = int.tryParse(value ?? '');
                    return days == null || days < 1 || days > 3650
                        ? 'Use a duration from 1 to 3,650 days.'
                        : null;
                  },
                ),
                if (!canEditRange)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'The page range is fixed after progress is recorded.',
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                final plan = QuranReadingPlan(
                  id: existing?.id ??
                      DateTime.now().microsecondsSinceEpoch.toString(),
                  title: title.trim(),
                  startPage: int.parse(startPage),
                  endPage: int.parse(endPage),
                  currentPage: existing == null
                      ? null
                      : canEditRange
                          ? int.parse(startPage) - 1
                          : existing.currentPage,
                  startedAt: existing?.startedAt ?? DateTime.now(),
                  targetDays: int.parse(targetDays),
                  status: existing?.status ?? QuranReadingPlanStatus.active,
                  lastProgressAt: existing?.lastProgressAt,
                );
                if (existing == null) {
                  await tracker.addReadingPlan(plan);
                } else {
                  await tracker.updateReadingPlan(plan);
                }
                if (!dialogContext.mounted || !context.mounted) return;
                Navigator.pop(dialogContext);
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      existing == null
                          ? 'Reading plan created.'
                          : 'Plan saved.',
                    ),
                  ),
                );
              } catch (error) {
                if (!dialogContext.mounted || !context.mounted) return;
                messenger.showSnackBar(
                  SnackBar(
                      content: Text('Could not save reading plan: $error')),
                );
              }
            },
            child: Text(existing == null ? 'Create plan' : 'Save plan'),
          ),
        ],
      ),
    );
  }

  Future<void> _recordProgress(
    BuildContext context,
    QuranReadingPlan plan,
  ) async {
    if (!plan.isActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Resume this plan before logging pages.')),
      );
      return;
    }
    final tracker = context.read<QuranTracker>();
    final messenger = ScaffoldMessenger.of(context);
    final formKey = GlobalKey<FormState>();
    final suggested = (plan.currentPage + plan.recommendedPagesPerDay())
        .clamp(plan.currentPage + 1, plan.endPage);
    var pageText = suggested.toString();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Record reading progress'),
        content: Form(
          key: formKey,
          child: TextFormField(
            initialValue: pageText,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Completed through page',
              helperText:
                  'Enter ${plan.currentPage + 1}–${plan.endPage}. Progress cannot move backwards.',
            ),
            onChanged: (value) => pageText = value,
            validator: (value) {
              final page = int.tryParse(value ?? '');
              return page == null ||
                      page <= plan.currentPage ||
                      page > plan.endPage
                  ? 'Enter a page from ${plan.currentPage + 1} to ${plan.endPage}.'
                  : null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                await tracker.recordReadingPlanProgress(
                  plan.id,
                  int.parse(pageText),
                );
                if (!dialogContext.mounted || !context.mounted) return;
                Navigator.pop(dialogContext);
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      int.parse(pageText) == plan.endPage
                          ? 'Reading plan completed. Well done.'
                          : 'Reading progress saved.',
                    ),
                  ),
                );
              } catch (error) {
                if (!dialogContext.mounted || !context.mounted) return;
                messenger.showSnackBar(
                  SnackBar(content: Text('Could not save progress: $error')),
                );
              }
            },
            child: const Text('Save progress'),
          ),
        ],
      ),
    );
  }

  Future<void> _setPaused(
    BuildContext context,
    QuranReadingPlan plan, {
    required bool paused,
  }) async {
    try {
      await context
          .read<QuranTracker>()
          .setReadingPlanPaused(plan.id, paused: paused);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update plan status: $error')),
      );
    }
  }

  Future<void> _deletePlan(
    BuildContext context,
    QuranReadingPlan plan,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete reading plan?'),
        content: Text('“${plan.title}” and its progress will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await context.read<QuranTracker>().deleteReadingPlan(plan.id);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete reading plan: $error')),
      );
    }
  }
}

class _PlanSectionTitle extends StatelessWidget {
  const _PlanSectionTitle({required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          Text(description, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _ReadingPlanCard extends StatelessWidget {
  const _ReadingPlanCard({
    required this.plan,
    required this.onEdit,
    required this.onRecordProgress,
    required this.onPause,
    required this.onDelete,
  });

  final QuranReadingPlan plan;
  final VoidCallback onEdit;
  final VoidCallback onRecordProgress;
  final VoidCallback onPause;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = plan.progress.clamp(0.0, 1.0);
    final statusLabel = switch (plan.status) {
      QuranReadingPlanStatus.active => 'Active',
      QuranReadingPlanStatus.paused => 'Paused',
      QuranReadingPlanStatus.completed => 'Completed',
    };
    final pace = plan.recommendedPagesPerDay();
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(plan.title, style: theme.textTheme.titleMedium),
                ),
                Chip(
                  label: Text(statusLabel),
                  visualDensity: VisualDensity.compact,
                ),
                PopupMenuButton<String>(
                  tooltip: 'Reading plan actions',
                  onSelected: (action) {
                    switch (action) {
                      case 'edit':
                        onEdit();
                      case 'pause':
                        onPause();
                      case 'delete':
                        onDelete();
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit details'),
                    ),
                    if (plan.status != QuranReadingPlanStatus.completed)
                      PopupMenuItem(
                        value: 'pause',
                        child: Text(
                          plan.status == QuranReadingPlanStatus.paused
                              ? 'Resume plan'
                              : 'Pause plan',
                        ),
                      ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete'),
                    ),
                  ],
                ),
              ],
            ),
            Text(
              'Pages ${plan.startPage}–${plan.endPage} · '
              '${DateFormat.yMMMd().format(plan.startedAt.toLocal())} start',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Semantics(
              label:
                  '${(progress * 100).round()} percent complete, page ${plan.currentPage} of ${plan.endPage}',
              child: LinearProgressIndicator(value: progress, minHeight: 8),
            ),
            const SizedBox(height: 8),
            Text(
              '${plan.pagesCompleted} of ${plan.totalPages} pages · '
              '${plan.pagesRemaining} remaining',
            ),
            const SizedBox(height: 4),
            Text(
              plan.status == QuranReadingPlanStatus.active
                  ? 'Today: ${plan.pagesDueToday} due · '
                      'Suggested pace: $pace ${pace == 1 ? 'page' : 'pages'} / day'
                  : plan.status == QuranReadingPlanStatus.paused
                      ? 'Paused · ${plan.pagesRemaining} pages remain'
                      : 'Completed · ${plan.totalPages} pages read',
              style: theme.textTheme.bodySmall,
            ),
            if (plan.lastProgressAt != null)
              Text(
                'Last progress: '
                '${DateFormat.yMMMd().format(plan.lastProgressAt!.toLocal())}',
                style: theme.textTheme.bodySmall,
              ),
            if (plan.isActive) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  onPressed: onRecordProgress,
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: const Text('Record pages'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyPlans extends StatelessWidget {
  const _EmptyPlans({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.menu_book_outlined, size: 56),
            const SizedBox(height: 12),
            Text(
              'Make a reading plan that fits your life',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            const Text(
              'Choose a page range and duration. Record progress as you read, '
              'and adjust the pace whenever you need.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('Create a plan'),
            ),
          ],
        ),
      ),
    );
  }
}
