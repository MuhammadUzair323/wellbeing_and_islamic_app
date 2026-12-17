import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../domain/islamic_models.dart';
import '../trackers/charity_tracker.dart';

class SadaqahPage extends StatelessWidget {
  const SadaqahPage({super.key});

  static const _currencies = [
    'USD',
    'EUR',
    'GBP',
    'SAR',
    'AED',
    'PKR',
    'INR',
    'MYR',
    'NGN',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sadaqah & Charity'),
        actions: [
          IconButton(
            tooltip: 'Add charity log',
            icon: const Icon(Icons.add),
            onPressed: () => _showLogDialog(context),
          ),
        ],
      ),
      body: Consumer<CharityTracker>(
        builder: (context, tracker, child) {
          if (!tracker.isInitialized) {
            return const Center(child: CircularProgressIndicator());
          }
          return Column(
            children: [
              if (tracker.loadError != null)
                _CharityLoadNotice(message: tracker.loadError!),
              _SummaryCard(tracker: tracker),
              Expanded(
                child: tracker.charityLogs.isEmpty
                    ? const _EmptyState()
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
                        itemCount: tracker.charityLogs.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 4),
                        itemBuilder: (context, index) {
                          final log = tracker.charityLogs[index];
                          return _CharityLogTile(
                            log: log,
                            onEdit: () =>
                                _showLogDialog(context, existing: log),
                            onDelete: () => _deleteLog(context, log),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showLogDialog(context),
        icon: const Icon(Icons.volunteer_activism_outlined),
        label: const Text('Record charity'),
      ),
    );
  }

  Future<void> _showLogDialog(
    BuildContext context, {
    CharityLog? existing,
  }) async {
    final tracker = context.read<CharityTracker>();
    final formKey = GlobalKey<FormState>();
    final pageContext = context;
    var type = existing?.type ?? '';
    var amountText = existing == null ? '' : existing.amount.toStringAsFixed(2);
    var description = existing?.description ?? '';
    var currency = existing?.currency ?? 'USD';
    var isJariyah = existing?.isSadaqahJariyah ?? false;
    final messenger = ScaffoldMessenger.of(context);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Record charity' : 'Edit charity'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: type,
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: 60,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      hintText: 'Zakat, food, education...',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a charity category.'
                        : null,
                    onChanged: (value) => type = value,
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: amountText,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d*\.?\d{0,2}'),
                            ),
                          ],
                          decoration: InputDecoration(
                            labelText: 'Amount',
                            prefixText: '$currency ',
                          ),
                          onChanged: (value) => amountText = value,
                          validator: (value) {
                            final amount = double.tryParse(value?.trim() ?? '');
                            if (amount == null || !amount.isFinite) {
                              return 'Enter a valid amount.';
                            }
                            if (amount <= 0) return 'Amount must be positive.';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      DropdownButtonFormField<String>(
                        initialValue: currency,
                        decoration: const InputDecoration(
                          labelText: 'Currency',
                        ),
                        items: _currencies
                            .map(
                              (code) => DropdownMenuItem(
                                value: code,
                                child: Text(code),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() => currency = value);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    initialValue: description,
                    maxLength: 500,
                    maxLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Note (optional)',
                    ),
                    onChanged: (value) => description = value,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Ongoing Sadaqah Jariyah'),
                    value: isJariyah,
                    onChanged: (value) =>
                        setDialogState(() => isJariyah = value),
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
                final log = CharityLog(
                  id: existing?.id ??
                      DateTime.now().microsecondsSinceEpoch.toString(),
                  date: existing?.date ?? DateTime.now(),
                  type: type.trim(),
                  amount: double.parse(amountText.trim()),
                  currency: currency,
                  description: description.trim(),
                  isSadaqahJariyah: isJariyah,
                );
                try {
                  if (existing == null) {
                    await tracker.addCharityLog(log);
                  } else {
                    await tracker.updateCharityLog(log);
                  }
                  if (!dialogContext.mounted || !pageContext.mounted) return;
                  Navigator.pop(dialogContext);
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        existing == null
                            ? 'Charity log added.'
                            : 'Charity log updated.',
                      ),
                    ),
                  );
                } catch (error) {
                  if (!dialogContext.mounted || !pageContext.mounted) return;
                  messenger.showSnackBar(
                    SnackBar(
                        content: Text('Could not save charity log: $error')),
                  );
                }
              },
              child: Text(existing == null ? 'Save' : 'Save changes'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteLog(BuildContext context, CharityLog log) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete charity log?'),
        content: const Text('This entry will be permanently removed.'),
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
      await context.read<CharityTracker>().deleteCharityLog(log.id);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete charity log: $error')),
      );
    }
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.tracker});

  final CharityTracker tracker;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month);
    final nextMonth = DateTime(now.year, now.month + 1);
    final lifetime = tracker.getAmountsByCurrency();
    final thisMonth = tracker.getAmountsByCurrency(
      start: monthStart,
      end: nextMonth,
    );
    final jariyah = tracker.getAmountsByCurrency(sadaqahJariyahOnly: true);
    final monthEntryCount =
        tracker.getCharityCountForRange(monthStart, nextMonth);

    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your giving', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            _CurrencyTotals(label: 'All time', totals: lifetime),
            const SizedBox(height: 8),
            _CurrencyTotals(label: 'This month', totals: thisMonth),
            const SizedBox(height: 8),
            Text(
              '$monthEntryCount ${monthEntryCount == 1 ? 'gift' : 'gifts'} recorded this month',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            for (final currency in thisMonth.keys) ...[
              const SizedBox(height: 6),
              Text(
                '$currency by category',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              Wrap(
                spacing: 6,
                runSpacing: 0,
                children: tracker
                    .getAmountsByType(
                      currency: currency,
                      start: monthStart,
                      endExclusive: nextMonth,
                    )
                    .entries
                    .map(
                      (entry) => Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          '${entry.key}: ${_formatCurrency(entry.value, currency)}',
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
            if (jariyah.isNotEmpty) ...[
              const SizedBox(height: 8),
              _CurrencyTotals(label: 'Sadaqah Jariyah', totals: jariyah),
            ],
            const SizedBox(height: 8),
            Text(
              'Totals stay separated by currency; no exchange rates are assumed.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrencyTotals extends StatelessWidget {
  const _CurrencyTotals({required this.label, required this.totals});

  final String label;
  final Map<String, double> totals;

  @override
  Widget build(BuildContext context) {
    final text = totals.isEmpty
        ? '—'
        : totals.entries
            .map((entry) => _formatCurrency(entry.value, entry.key))
            .join('  ·  ');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      ],
    );
  }
}

class _CharityLogTile extends StatelessWidget {
  const _CharityLogTile({
    required this.log,
    required this.onEdit,
    required this.onDelete,
  });

  final CharityLog log;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(
          log.isSadaqahJariyah
              ? Icons.volunteer_activism_outlined
              : Icons.favorite_outline,
          color: Theme.of(context).colorScheme.primary,
        ),
        title: Text(log.type),
        subtitle: Text(
          [
            DateFormat.yMMMd().format(log.date.toLocal()),
            if (log.description.isNotEmpty) log.description,
            if (log.isSadaqahJariyah) 'Ongoing Sadaqah Jariyah',
          ].join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _formatCurrency(log.amount, log.currency),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            PopupMenuButton<String>(
              tooltip: 'Charity log actions',
              onSelected: (action) => action == 'edit' ? onEdit() : onDelete(),
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.volunteer_activism_outlined,
                size: 52,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(
                'No charity entries yet',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              const Text('Record a gift to keep a private giving history.'),
            ],
          ),
        ),
      ),
    );
  }
}

class _CharityLoadNotice extends StatelessWidget {
  const _CharityLoadNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: ListTile(
        leading: const Icon(Icons.warning_amber_outlined),
        title: const Text('Giving history notice'),
        subtitle: Text(message),
      ),
    );
  }
}

String _formatCurrency(double amount, String currency) {
  return NumberFormat.currency(name: currency).format(amount);
}
