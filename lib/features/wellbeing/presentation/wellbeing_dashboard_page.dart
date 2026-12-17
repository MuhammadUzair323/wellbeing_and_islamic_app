import 'package:flutter/material.dart';
import 'mood_journal_page.dart';
import 'routine_page.dart';
import 'screen_time_page.dart';

/// Maximum content width for wide desktop/web screens (editorial canvas).
const double _kMaxContentWidth = 960.0;

class WellbeingDashboardPage extends StatelessWidget {
  const WellbeingDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Wellbeing'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(icon: Icon(Icons.mood_outlined), text: 'Mood journal'),
              Tab(icon: Icon(Icons.checklist_outlined), text: 'Routines'),
              Tab(
                  icon: Icon(Icons.phone_android_outlined),
                  text: 'Screen time'),
            ],
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
            child: const TabBarView(
              children: [
                MoodJournalPage(),
                RoutinePage(),
                ScreenTimePage(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
