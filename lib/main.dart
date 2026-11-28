import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/database/database_service.dart';
import 'core/storage/vault_sync_service.dart';
import 'core/theme/app_theme.dart';
import 'features/daily_planner/screens/daily_planner_screen.dart';
import 'features/dashboard/screens/home_dashboard_screen.dart';
import 'features/gs_syllabus/screens/gs_syllabus_screen.dart';
import 'features/settings/screens/settings_screen.dart';
import 'features/study_tracker/screens/study_tracker_screen.dart';
import 'features/timetable/screens/timetable_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Enforce pure black system navigation bar & status bar on Android
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: AppTheme.pureBlack,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  // Initialize SQLite & auto-restore if empty
  await DatabaseService.instance.initialize();

  runApp(
    const ProviderScope(
      child: FocusVaultApp(),
    ),
  );
}

class FocusVaultApp extends StatelessWidget {
  const FocusVaultApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FocusVault',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.amoledDarkTheme,
      home: const MainNavigationScreen(),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _checkFirstLaunchStoragePrompt();
  }

  Future<void> _checkFirstLaunchStoragePrompt() async {
    final prompted = await VaultSyncService.instance.hasPromptedStorageGrant();
    if (!prompted && mounted) {
      await VaultSyncService.instance.markStorageGrantPrompted();
      _showStorageGrantExplanationDialog();
    }
  }

  void _showStorageGrantExplanationDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.shield_outlined, color: AppTheme.accentGold),
            SizedBox(width: 8),
            Text('Uninstall-Proof Vault', style: TextStyle(fontSize: 18)),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'FocusVault is 100% offline and stores your study history, syllabus progress, and playlists locally.',
              style: TextStyle(color: AppTheme.textPrimary, fontSize: 13, height: 1.4),
            ),
            SizedBox(height: 10),
            Text(
              'To guarantee that your data is never lost when you uninstall or update the APK, FocusVault auto-syncs backups to your device\'s public Documents folder (Documents/FocusVault/).',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.4),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await VaultSyncService.instance.requestStoragePermissions();
              await VaultSyncService.instance.executeAtomicBackup();
            },
            child: const Text('Enable Persistent Vault'),
          ),
        ],
      ),
    );
  }

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeDashboardScreen(onTabSelected: _onTabSelected),
      const StudyTrackerScreen(),
      const GsSyllabusScreen(),
      const DailyPlannerScreen(),
      const TimetableScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _onTabSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.timer_outlined),
            selectedIcon: Icon(Icons.timer),
            label: 'Tracker',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories),
            label: 'Syllabus',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist),
            label: 'Planner',
          ),
          NavigationDestination(
            icon: Icon(Icons.schedule_outlined),
            selectedIcon: Icon(Icons.schedule),
            label: 'Timetable',
          ),
        ],
      ),
    );
  }
}
