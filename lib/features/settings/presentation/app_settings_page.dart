import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wellbeing_and_islamic_app/core/backup/app_backup_service.dart';
import 'package:wellbeing_and_islamic_app/core/onboarding/onboarding_page.dart';
import 'package:wellbeing_and_islamic_app/core/settings/app_settings_tracker.dart';

class AppSettingsPage extends StatefulWidget {
  const AppSettingsPage({super.key});

  @override
  State<AppSettingsPage> createState() => _AppSettingsPageState();
}

class _AppSettingsPageState extends State<AppSettingsPage> {
  final _backupService = AppBackupService();
  bool _isSharing = false;
  bool _isImporting = false;

  Future<void> _shareBackup() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    try {
      final backup = await _backupService.createBackupJson();
      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          title: 'Wellbeing and Islamic app backup',
          subject: 'Your private app data backup',
          text: backup,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage('Could not create or share backup: $error');
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  Future<void> _copyBackup() async {
    try {
      final backup = await _backupService.createBackupJson();
      await Clipboard.setData(ClipboardData(text: backup));
      if (!mounted) return;
      _showMessage('Backup copied to the clipboard.');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Could not copy backup: $error');
    }
  }

  Future<void> _pasteAndImportBackup() async {
    if (_isImporting) return;
    ClipboardData? clipboard;
    try {
      clipboard = await Clipboard.getData(Clipboard.kTextPlain);
    } catch (error) {
      if (!mounted) return;
      _showMessage('Could not read the clipboard: $error');
      return;
    }
    if (!mounted) return;
    final initialValue = clipboard?.text ?? '';
    final content = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        var pastedBackup = initialValue;
        return AlertDialog(
          title: const Text('Restore from backup'),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Paste a backup JSON file or use the content copied from '
                    'this app. The backup is validated before any data changes.',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: initialValue,
                    onChanged: (value) => pastedBackup = value,
                    minLines: 5,
                    maxLines: 10,
                    maxLength: 10 * 1024 * 1024,
                    keyboardType: TextInputType.multiline,
                    decoration: const InputDecoration(
                      labelText: 'Backup JSON',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                      counterText: '',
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
              onPressed: () => Navigator.pop(dialogContext, pastedBackup),
              child: const Text('Validate backup'),
            ),
          ],
        );
      },
    );
    if (!mounted || content == null) return;

    late final AppBackupPreview preview;
    try {
      preview = _backupService.previewBackupJson(content);
    } on AppBackupException catch (error) {
      _showMessage(error.message);
      return;
    } catch (error) {
      _showMessage('Could not validate backup: $error');
      return;
    }

    final replaceExisting = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Choose restore behavior'),
        content: Text(
          'This backup contains ${preview.keyCount} app data entries, '
          'exported ${DateFormat.yMMMd().format(preview.exportedAt.toLocal())}. '
          'Replacing removes current app data before restoring. Merging '
          'preserves local keys absent from the backup, while backed-up values '
          'replace matching keys.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Merge'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Replace'),
          ),
        ],
      ),
    );
    if (!mounted || replaceExisting == null) return;

    setState(() => _isImporting = true);
    try {
      final result = await _backupService.importBackupJson(
        content,
        replaceExisting: replaceExisting,
      );
      if (!mounted) return;
      _showMessage(
        'Restored ${result.importedKeyCount} settings and data entries. '
        'Restart the app to refresh all trackers.',
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage('Could not restore backup: $error');
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsTracker>();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings & backup')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Appearance', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Card(
            child: RadioGroup<AppThemePreference>(
              groupValue: settings.themePreference,
              onChanged: _updateTheme,
              child: Column(
                children: [
                  for (final preference in AppThemePreference.values)
                    RadioListTile<AppThemePreference>(
                      value: preference,
                      title: Text(_themeLabel(preference)),
                      secondary: Icon(_themeIcon(preference)),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              title: const Text('Islamic Hub'),
              subtitle: const Text(
                'Include prayer, Quran and Islamic practice tools in the app.',
              ),
              secondary: const Icon(Icons.mosque_outlined),
              value: settings.isIslamicEdition,
              onChanged: _updateEdition,
            ),
          ),
          const SizedBox(height: 24),
          Text('Private data backup',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your wellbeing, focus and Islamic logs stay on this '
                    'device unless you explicitly share a backup. Backups '
                    'are unencrypted JSON; store shared copies securely.',
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _isSharing ? null : _shareBackup,
                    icon: _isSharing
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.ios_share),
                    label: Text(_isSharing ? 'Preparing…' : 'Share backup'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _isSharing ? null : _copyBackup,
                    icon: const Icon(Icons.copy_outlined),
                    label: const Text('Copy backup JSON'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _isImporting ? null : _pasteAndImportBackup,
                    icon: _isImporting
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.restore),
                    label: Text(
                      _isImporting ? 'Restoring…' : 'Restore from clipboard',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: ListTile(
              leading: const Icon(Icons.auto_awesome_outlined),
              title: const Text('Replay introduction'),
              subtitle: const Text('Walk through the onboarding steps again.'),
              onTap: _openReplayOnboarding,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Restore replaces local tracker data when selected. Keep a copy '
            'of your current backup before replacing it.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Future<void> _openReplayOnboarding() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => OnboardingPage(
          onCompleted: () {
            Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  Future<void> _updateTheme(AppThemePreference? value) async {
    if (value == null) return;
    try {
      await context.read<AppSettingsTracker>().setThemePreference(value);
    } catch (error) {
      if (!mounted) return;
      _showMessage('Could not save appearance setting: $error');
    }
  }

  Future<void> _updateEdition(bool value) async {
    try {
      await context.read<AppSettingsTracker>().setIslamicEdition(value);
    } catch (error) {
      if (!mounted) return;
      _showMessage('Could not save edition setting: $error');
    }
  }

  String _themeLabel(AppThemePreference preference) => switch (preference) {
        AppThemePreference.system => 'Follow device',
        AppThemePreference.light => 'Light',
        AppThemePreference.dark => 'Dark',
      };

  IconData _themeIcon(AppThemePreference preference) => switch (preference) {
        AppThemePreference.system => Icons.brightness_auto_outlined,
        AppThemePreference.light => Icons.light_mode_outlined,
        AppThemePreference.dark => Icons.dark_mode_outlined,
      };
}
