import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wellbeing_and_islamic_app/core/settings/app_settings_tracker.dart';
import 'package:wellbeing_and_islamic_app/core/widgets/app_emblem.dart';
import 'package:wellbeing_and_islamic_app/core/widgets/tactile_tilt_card.dart';

/// Skippable 3-step first-time intro shown once (persisted via
/// [StorageKeys.hasSeenOnboarding]); replayable from Settings.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({required this.onCompleted, super.key});

  final VoidCallback onCompleted;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
      );
    } else {
      widget.onCompleted();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<AppSettingsTracker>();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const AppEmblem(size: 36, showGlow: true),
                      TextButton(
                        onPressed: widget.onCompleted,
                        child: const Text('Skip'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (index) =>
                        setState(() => _currentPage = index),
                    children: [
                      const _OnboardingStep(
                        title: 'Calm Focus & Daily Rhythm',
                        description:
                            'Designed around deep focus sessions, mindful breathing breaks, and gentle daily habits that support your well-being without notification spam.',
                        icon: Icons.timer_outlined,
                      ),
                      const _OnboardingStep(
                        title: 'Strictly Local & Private',
                        description:
                            'Your focus logs, notes, prayer history, and mood entries never leave your device. No cloud accounts, no analytics SDKs, and zero telemetry.',
                        icon: Icons.lock_outline,
                      ),
                      _EditionStep(
                        isIslamicEdition: settings.isIslamicEdition,
                        onChanged: (enabled) =>
                            settings.setIslamicEdition(enabled),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: List.generate(
                          3,
                          (index) => Container(
                            margin: const EdgeInsets.only(right: 6),
                            width: _currentPage == index ? 24 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: _currentPage == index
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outlineVariant,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                      FilledButton(
                        onPressed: _nextPage,
                        child: Text(_currentPage == 2
                            ? 'Get started'
                            : 'Continue'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingStep extends StatelessWidget {
  const _OnboardingStep({
    required this.title,
    required this.description,
    required this.icon,
  });

  final String title;
  final String description;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TactileTiltCard(
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: theme.colorScheme.outlineVariant,
                    width: 0.5),
              ),
              child: Icon(icon, size: 64, color: theme.colorScheme.primary),
            ),
          ),
          const SizedBox(height: 36),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontFamily: 'Georgia',
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            description,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _EditionStep extends StatelessWidget {
  const _EditionStep({
    required this.isIslamicEdition,
    required this.onChanged,
  });

  final bool isIslamicEdition;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TactileTiltCard(
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: theme.colorScheme.outlineVariant,
                    width: 0.5),
              ),
              child: Icon(Icons.mosque_outlined,
                  size: 64, color: theme.colorScheme.secondary),
            ),
          ),
          const SizedBox(height: 36),
          Text(
            'Tailor Your Experience',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontFamily: 'Georgia',
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Would you like to include the Islamic Hub (Prayers, Quran, '
            'Dhikr, Duas, Fasting, & Charity) alongside Focus & Wellbeing?',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          SwitchListTile(
            title: const Text('Include Islamic Hub'),
            subtitle: const Text('Prayer tracker, Quran logs, Dhikr & Duas'),
            value: isIslamicEdition,
            onChanged: onChanged,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            tileColor: theme.colorScheme.surfaceContainerLow,
          ),
        ],
      ),
    );
  }
}
