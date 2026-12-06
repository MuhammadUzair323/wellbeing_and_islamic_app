import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/domain/quran_log.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/presentation/quran/quran_reading_plans_page.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/quran_tracker.dart';

class QuranPage extends StatelessWidget {
  const QuranPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quran Tracker'),
        actions: [
          IconButton(
            tooltip: 'Quran reading plans',
            icon: const Icon(Icons.bookmarks_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const QuranReadingPlansPage(),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Set daily page target',
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => _editDailyTarget(context),
          ),
        ],
      ),
      body: Consumer<QuranTracker>(
        builder: (context, tracker, child) {
          if (!tracker.isInitialized) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              _QuranOverview(tracker: tracker),
              if (tracker.loadError != null)
                _QuranLoadNotice(message: tracker.loadError!),
              _QuranStudyInsights(tracker: tracker),
              const Divider(height: 1),
              if (tracker.logs.isEmpty)
                const _QuranEmptyState()
              else
                for (final log in tracker.logs)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: _QuranLogTile(
                      log: log,
                      onEdit: () => _editLog(context, log),
                      onDelete: () => _deleteLog(context, log),
                    ),
                  ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editLog(context),
        icon: const Icon(Icons.add),
        label: const Text('Log reading'),
      ),
    );
  }

  Future<void> _editLog(BuildContext context, [QuranLog? existing]) async {
    final tracker = context.read<QuranTracker>();
    final formKey = GlobalKey<FormState>();
    var pagesText = existing?.pagesRead.toString() ?? '';
    var surahName = existing?.surahName ?? '';
    var juzText = existing?.juzNumber?.toString() ?? '';
    var lastPageText = existing?.lastPageRead?.toString() ?? '';
    var note = existing?.note ?? '';
    var reflection = existing?.reflection ?? '';
    final messenger = ScaffoldMessenger.of(context);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title:
            Text(existing == null ? 'Log Quran reading' : 'Edit reading log'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: pagesText,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Pages read',
                    helperText: 'Enter a value from 1 to 604.',
                  ),
                  onChanged: (value) => pagesText = value,
                  validator: (value) {
                    final pages = int.tryParse(value ?? '');
                    return pages == null || pages < 1 || pages > 604
                        ? 'Enter a valid page count.'
                        : null;
                  },
                ),
                TextFormField(
                  initialValue: surahName,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.words,
                  decoration:
                      const InputDecoration(labelText: 'Surah (optional)'),
                  onChanged: (value) => surahName = value,
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        initialValue: juzText,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Juz (1–30)'),
                        onChanged: (value) => juzText = value,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return null;
                          }
                          final juz = int.tryParse(value);
                          return juz == null || juz < 1 || juz > 30
                              ? 'Use 1–30.'
                              : null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        initialValue: lastPageText,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Furthest page'),
                        onChanged: (value) => lastPageText = value,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return null;
                          }
                          final page = int.tryParse(value);
                          return page == null || page < 1 || page > 604
                              ? 'Use 1–604.'
                              : null;
                        },
                      ),
                    ),
                  ],
                ),
                TextFormField(
                  initialValue: note,
                  maxLength: 300,
                  maxLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Study note (optional)',
                    hintText: 'Page range, topic, or context',
                  ),
                  onChanged: (value) => note = value,
                ),
                TextFormField(
                  initialValue: reflection,
                  maxLength: 1200,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Personal reflection (optional)',
                    hintText:
                        'What stood out or what would you like to act on?',
                    alignLabelWithHint: true,
                  ),
                  onChanged: (value) => reflection = value,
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
              final log = QuranLog(
                id: existing?.id ?? '',
                date: existing?.date ?? DateTime.now(),
                pagesRead: int.parse(pagesText),
                note: _optionalText(note),
                surahName: _optionalText(surahName),
                juzNumber: _optionalInt(juzText),
                lastPageRead: _optionalInt(lastPageText),
                reflection: _optionalText(reflection),
              );
              try {
                if (existing == null) {
                  await tracker.addLog(log);
                } else {
                  await tracker.updateLog(log);
                }
                if (!dialogContext.mounted || !context.mounted) return;
                Navigator.pop(dialogContext);
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      existing == null
                          ? 'Quran reading logged.'
                          : 'Reading log updated.',
                    ),
                  ),
                );
              } catch (error) {
                if (!dialogContext.mounted || !context.mounted) return;
                messenger.showSnackBar(
                  SnackBar(content: Text('Could not save reading log: $error')),
                );
              }
            },
            child: Text(existing == null ? 'Save log' : 'Save changes'),
          ),
        ],
      ),
    );
  }

  Future<void> _editDailyTarget(BuildContext context) async {
    final tracker = context.read<QuranTracker>();
    var targetText = tracker.dailyTargetPages.toString();
    final formKey = GlobalKey<FormState>();
    final messenger = ScaffoldMessenger.of(context);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Daily page target'),
        content: Form(
          key: formKey,
          child: TextFormField(
            initialValue: targetText,
            autofocus: true,
            keyboardType: TextInputType.number,
            onChanged: (value) => targetText = value,
            decoration: const InputDecoration(
              labelText: 'Pages',
              helperText: 'Use 0 to turn the target off.',
            ),
            validator: (value) {
              final pages = int.tryParse(value ?? '');
              return pages == null || pages < 0 || pages > 604
                  ? 'Enter a value from 0 to 604.'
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
                await tracker.setDailyTarget(int.parse(targetText));
                if (!dialogContext.mounted || !context.mounted) return;
                Navigator.pop(dialogContext);
                messenger.showSnackBar(
                  const SnackBar(content: Text('Daily target updated.')),
                );
              } catch (error) {
                if (!dialogContext.mounted || !context.mounted) return;
                messenger.showSnackBar(
                  SnackBar(content: Text('Could not update target: $error')),
                );
              }
            },
            child: const Text('Save target'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteLog(BuildContext context, QuranLog log) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Quran log?'),
        content: const Text('This reading entry will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await context.read<QuranTracker>().deleteLog(log.id);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete reading log: $error')),
      );
    }
  }
}

class _QuranOverview extends StatelessWidget {
  const _QuranOverview({required this.tracker});

  final QuranTracker tracker;

  @override
  Widget build(BuildContext context) {
    final target = tracker.dailyTargetPages;
    final pagesToday = tracker.pagesReadToday;
    final progress = target == 0 ? 0.0 : (pagesToday / target).clamp(0.0, 1.0);
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _QuranStat(
                  label: 'Streak',
                  value: '${tracker.currentStreak} days',
                  icon: Icons.local_fire_department_outlined,
                ),
                _QuranStat(
                  label: 'Read today',
                  value: '$pagesToday pages',
                  icon: Icons.menu_book_outlined,
                ),
              ],
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(value: progress, minHeight: 7),
            const SizedBox(height: 8),
            Text(
              target == 0
                  ? 'No daily target set'
                  : 'Daily target: $pagesToday of $target pages',
            ),
          ],
        ),
      ),
    );
  }
}

class _QuranStat extends StatelessWidget {
  const _QuranStat({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 4),
        Text(value, style: Theme.of(context).textTheme.titleMedium),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _QuranLogTile extends StatelessWidget {
  const _QuranLogTile({
    required this.log,
    required this.onEdit,
    required this.onDelete,
  });

  final QuranLog log;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onEdit,
        leading: const Icon(Icons.menu_book_outlined),
        title:
            Text('${log.pagesRead} ${log.pagesRead == 1 ? 'page' : 'pages'}'),
        subtitle: Text(
          '${DateFormat.yMMMd().format(log.date.toLocal())}'
          '${log.surahName?.isNotEmpty == true ? ' · ${log.surahName}' : ''}'
          '${log.juzNumber == null ? '' : ' · Juz ${log.juzNumber}'}'
          '${log.note?.isNotEmpty == true ? '\n${log.note}' : ''}'
          '${log.reflection?.isNotEmpty == true ? '\nReflection: ${log.reflection}' : ''}',
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: PopupMenuButton<String>(
          tooltip: 'Reading log actions',
          onSelected: (action) => action == 'edit' ? onEdit() : onDelete(),
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
    );
  }
}

class _QuranEmptyState extends StatelessWidget {
  const _QuranEmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.menu_book_outlined, size: 52),
          const SizedBox(height: 12),
          Text(
            'Start your reading log',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          const Text('Record pages read and review your progress over time.'),
        ],
      ),
    );
  }
}

class _QuranStudyInsights extends StatelessWidget {
  const _QuranStudyInsights({required this.tracker});

  final QuranTracker tracker;

  @override
  Widget build(BuildContext context) {
    final week =
        tracker.getWeeklyPagesRead().entries.toList().reversed.toList();
    final maxPages = week.fold<int>(
      1,
      (maximum, entry) => entry.value > maximum ? entry.value : maximum,
    );
    final furthestPage = tracker.highestPageRead;

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Study progress',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            Wrap(
              spacing: 20,
              runSpacing: 8,
              children: [
                _QuranStat(
                  label: 'Pages logged',
                  value: '${tracker.totalPagesLogged}',
                  icon: Icons.menu_book_outlined,
                ),
                _QuranStat(
                  label: 'Reflections',
                  value: '${tracker.reflectionsCount}',
                  icon: Icons.edit_note_outlined,
                ),
                _QuranStat(
                  label: 'Furthest page',
                  value: furthestPage == null ? '—' : '$furthestPage / 604',
                  icon: Icons.bookmark_outline,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Pages read · last 7 days',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 78,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final entry in week)
                    Expanded(
                      child: Semantics(
                        label: '${DateFormat.EEEE().format(entry.key)}: '
                            '${entry.value} pages',
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                '${entry.value}',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                              const SizedBox(height: 3),
                              Container(
                                height: entry.value == 0
                                    ? 3
                                    : 29 * entry.value / maxPages,
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withValues(
                                        alpha: entry.value == 0 ? 0.25 : 0.85,
                                      ),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                DateFormat.E().format(entry.key),
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuranLoadNotice extends StatelessWidget {
  const _QuranLoadNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: ListTile(
        leading: const Icon(Icons.warning_amber_outlined),
        title: const Text('Reading data notice'),
        subtitle: Text(message),
      ),
    );
  }
}

String? _optionalText(String value) {
  final text = value.trim();
  return text.isEmpty ? null : text;
}

int? _optionalInt(String value) {
  final text = value.trim();
  return text.isEmpty ? null : int.tryParse(text);
}
