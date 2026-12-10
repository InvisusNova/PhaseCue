import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:phasecue/app.dart';
import 'package:phasecue/core/l10n/app_localizations.dart';
import 'package:phasecue/core/theme/app_theme.dart';
import 'package:phasecue/data/db/database_helper.dart';
import 'package:phasecue/data/models/exam.dart';
import 'package:phasecue/data/repositories/phasecue_repository.dart';
import 'package:phasecue/services/file_storage_service.dart';
import 'package:phasecue/services/home_widget_sync_service.dart';
import 'package:phasecue/services/notification_service.dart';
import 'package:phasecue/state/phasecue_store.dart';
import 'package:phasecue/ui/screens/backup_restore_screen.dart';
import 'package:phasecue/ui/screens/calendar_screen.dart';
import 'package:phasecue/ui/screens/documents_screen.dart';
import 'package:phasecue/ui/screens/exam_detail_screen.dart';
import 'package:phasecue/ui/screens/exam_form_screen.dart';
import 'package:phasecue/ui/screens/notes_planner_screen.dart';
import 'package:phasecue/ui/screens/reminders_screen.dart';
import 'package:phasecue/ui/screens/results_analytics_screen.dart';
import 'package:phasecue/ui/screens/settings_screen.dart';
import 'package:phasecue/ui/screens/splash_screen.dart';
import 'package:phasecue/ui/screens/widget_builder_screen.dart';
import 'package:phasecue/ui/widgets/animated_phasecue_logo.dart';
import 'package:provider/provider.dart';

void main() {
  setUpAll(() {
    DatabaseHelper.initializeForTests(noIsolate: true);
  });

  late Directory tempDir;
  final openedHelpers = <DatabaseHelper>[];

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('phasecue_widget_test_');
  });

  tearDown(() async {
    for (final h in openedHelpers) {
      await h.close();
    }
    openedHelpers.clear();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<PhaseCueStore> buildInitializedStore() async {
    final helper = DatabaseHelper(customPath: p.join(tempDir.path, 'ui.db'));
    openedHelpers.add(helper);
    final repo = PhaseCueRepository(helper);
    final store = PhaseCueStore(
      realRepository: repo,
      fileStorage: FileStorageService(customRootDir: tempDir.path),
      notificationService: NotificationService(testMode: true),
      homeWidgetSync: HomeWidgetSyncService(testMode: true),
    );
    await store.initialize();
    return store;
  }

  testWidgets('First launch displays empty state with English defaults',
      (tester) async {
    final store = await tester.runAsync(buildInitializedStore);

    await tester.pumpWidget(PhaseCueApp(store: store!, skipSplash: true));
    await tester.pump();

    expect(find.text('No Exams Added Yet'), findsOneWidget);
    expect(find.text('+ Add Your First Exam'), findsOneWidget);
    expect(find.text('Import Backup'), findsOneWidget);
    expect(store.exams, isEmpty);
  });

  testWidgets('One-click Hindi / English switching updates entire UI immediately',
      (tester) async {
    final store = await tester.runAsync(buildInitializedStore);

    await tester.pumpWidget(PhaseCueApp(store: store!, skipSplash: true));
    await tester.pump();

    expect(find.text('No Exams Added Yet'), findsOneWidget);

    await tester.runAsync(() => store.setLocaleCode('hi'));
    await tester.pump();

    expect(find.text('अभी कोई परीक्षा नहीं जोड़ी गई'), findsOneWidget);
    expect(store.settings.localeCode, 'hi');

    await tester.runAsync(() => store.setLocaleCode('en'));
    await tester.pump();

    expect(find.text('No Exams Added Yet'), findsOneWidget);
    expect(store.settings.localeCode, 'en');
  });

  testWidgets('Top 5 Upcoming Exams card displays serial 01-05 and responsive desktop sidebar',
      (tester) async {
    final store = await tester.runAsync(() async {
      final s = await buildInitializedStore();
      final now = DateTime.now();
      for (var i = 1; i <= 6; i++) {
        await s.saveExam(Exam(
          id: 'ex_$i',
          name: 'Competitive Exam $i',
          examDate: now.add(Duration(days: i * 10)),
          status: 'confirmed',
          createdAt: now,
          updatedAt: now,
        ));
      }
      return s;
    });

    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(PhaseCueApp(store: store!, skipSplash: true));
    await tester.pump();

    expect(find.text('TOP 5 UPCOMING EXAMS'), findsOneWidget);
    expect(find.text('01'), findsOneWidget);
    expect(find.text('05'), findsOneWidget);
    expect(find.text('Competitive Exam 1'), findsWidgets);
    expect(find.text('Competitive Exam 6'), findsNothing);
    expect(find.text('Widget Management'), findsWidgets);
    expect(find.text('Backup & Restore'), findsWidgets);
  });

  testWidgets('Demo mode displays banner and restores clean empty real database on exit',
      (tester) async {
    final store = await tester.runAsync(buildInitializedStore);

    await tester.pumpWidget(PhaseCueApp(store: store!, skipSplash: true));
    await tester.pump();
    expect(find.text('No Exams Added Yet'), findsOneWidget);

    await tester.runAsync(() => store.enterDemoMode());
    await tester.pump();

    expect(find.text('TOP 5 UPCOMING EXAMS'), findsOneWidget);
    expect(find.text('Exit Demo'), findsOneWidget);

    await tester.runAsync(() => store.exitDemoMode());
    await tester.pump();

    expect(find.text('No Exams Added Yet'), findsOneWidget);
    expect(store.exams, isEmpty);
  });

  testWidgets('Responsive mobile layout renders bottom nav without overflow',
      (tester) async {
    final store = await tester.runAsync(() async {
      final s = await buildInitializedStore();
      await s.enterDemoMode();
      return s;
    });

    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(PhaseCueApp(store: store!, skipSplash: true));
    await tester.pump();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('My Exams'), findsOneWidget);
    expect(find.text('Calendar'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);

    await tester.runAsync(() => store.exitDemoMode());
  });

  testWidgets(
      'Small smartphone (320x568) with 1.3x font scale and bottom tabs renders without overflow',
      (tester) async {
    final store = await tester.runAsync(() async {
      final s = await buildInitializedStore();
      await s.enterDemoMode();
      return s;
    });

    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 568),
          textScaler: TextScaler.linear(1.3),
        ),
        child: PhaseCueApp(store: store!, skipSplash: true),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('My Exams'));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Calendar'));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('More'));
    await tester.pump();
    expect(find.text('Widget Management'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.runAsync(() => store.exitDemoMode());
  });

  testWidgets(
      'Landscape phone (640x360), Tablet (768x1024), and Desktop (1440x900) shells adapt navigation tiers',
      (tester) async {
    final store = await tester.runAsync(() async {
      final s = await buildInitializedStore();
      await s.enterDemoMode();
      return s;
    });

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // Landscape phone: NavigationRail + compact top bar
    tester.view.physicalSize = const Size(640, 360);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpWidget(PhaseCueApp(store: store!, skipSplash: true));
    await tester.pump();
    expect(find.byKey(const ValueKey<String>('tablet_nav_rail')), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Tablet portrait: NavigationRail + 2-column dashboard
    tester.view.physicalSize = const Size(768, 1024);
    await tester.pump();
    expect(find.byKey(const ValueKey<String>('tablet_nav_rail')), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Desktop wide: Collapsible sidebar
    tester.view.physicalSize = const Size(1440, 900);
    await tester.pump();
    expect(find.byKey(const ValueKey<String>('tablet_nav_rail')), findsNothing);
    final toggleFinder = find.byKey(const ValueKey<String>('sidebar_toggle_btn'));
    expect(toggleFinder, findsOneWidget);
    expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
    await tester.tap(toggleFinder);
    await tester.pump();
    expect(
      find.descendant(
        of: toggleFinder,
        matching: find.byIcon(Icons.chevron_right_rounded),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.runAsync(() => store.exitDemoMode());
  });

  testWidgets(
      'All secondary screens render cleanly on 320x568 Hindi (1.3x scale) and 1440x900 English desktops',
      (tester) async {
    final store = await tester.runAsync(() async {
      final s = await buildInitializedStore();
      await s.enterDemoMode();
      return s;
    });

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    Widget wrapScreen(
      Widget child, {
      required Size size,
      required double scale,
      ThemeMode themeMode = ThemeMode.dark,
    }) {
      return MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(scale),
        ),
        child: ChangeNotifierProvider<PhaseCueStore>.value(
          value: store!,
          child: Consumer<PhaseCueStore>(
            builder: (_, st, _) => MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: themeMode,
              locale: st.settings.locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: Scaffold(body: child),
            ),
          ),
        ),
      );
    }

    final firstExamId = store!.exams.first.id;
    final screens = <Widget>[
      CalendarScreen(onOpenExamId: (_) {}),
      const RemindersScreen(),
      const DocumentsScreen(),
      const NotesPlannerScreen(),
      const ResultsAnalyticsScreen(),
      const BackupRestoreScreen(),
      WidgetBuilderScreen(onOpenExam: (_) {}),
      SettingsScreen(onNavigate: (_) {}),
      const ExamFormScreen(embeddedInShell: true),
      ExamDetailScreen(examId: firstExamId),
    ];

    // Pass 1: Worst-case small phone (320x568) in Hindi at 1.3x OS font scale (Dark Mode)
    await tester.runAsync(() => store.setLocaleCode('hi'));
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    for (final screen in screens) {
      await tester.pumpWidget(
        wrapScreen(screen, size: const Size(320, 568), scale: 1.3),
      );
      await tester.pump();
      expect(tester.takeException(), isNull,
          reason: '${screen.runtimeType} overflowed/errored on 320x568 Hindi');
    }

    // Pass 2: Desktop (1440x900) in English at 1.0x scale (Light Mode)
    await tester.runAsync(() => store.setLocaleCode('en'));
    tester.view.physicalSize = const Size(1440, 900);
    for (final screen in screens) {
      await tester.pumpWidget(
        wrapScreen(
          screen,
          size: const Size(1440, 900),
          scale: 1.0,
          themeMode: ThemeMode.light,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull,
          reason: '${screen.runtimeType} errored on 1440x900 Light Mode');
    }

    // Pass 3: Full PhaseCueApp shell in Light Mode
    await tester.runAsync(() => store.setThemePreference('light'));
    tester.view.physicalSize = const Size(360, 740);
    await tester.pumpWidget(PhaseCueApp(store: store, skipSplash: true));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.runAsync(() => store.setThemePreference('dark'));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() => store.exitDemoMode());
  });

  testWidgets(
      'Animated splash stays >= 5s with orbital logo and bottom loader before Dashboard',
      (tester) async {
    final store = await tester.runAsync(buildInitializedStore);

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(PhaseCueApp(store: store!, skipSplash: false));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(AnimatedPhaseCueLogo), findsOneWidget);
    expect(find.textContaining('Next'), findsNothing);
    expect(find.text('Initializing offline workspace...'), findsOneWidget);

    // At 2.05s it must STILL remain on SplashScreen (unlike old 1.1s skip)
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('Preparing exam timelines & alerts...'), findsOneWidget);

    // At 4.05s it stays visible in final launch preparation stage
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('Launching your exam companion...'), findsOneWidget);

    // Past 5.0s + 420ms AnimatedSwitcher fade transitions smoothly into Dashboard
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('No Exams Added Yet'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'Splash screen adapts across 320dp 1.3x Hindi, Light Mode, landscape and desktop without overflow',
      (tester) async {
    final viewports = <(Size, double, ThemeMode, Locale)>[
      (const Size(320, 568), 1.3, ThemeMode.dark, const Locale('hi')),
      (const Size(320, 568), 1.3, ThemeMode.light, const Locale('en')),
      (const Size(640, 360), 1.0, ThemeMode.light, const Locale('en')),
      (const Size(1440, 900), 1.0, ThemeMode.dark, const Locale('en')),
    ];

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    for (final (size, scale, themeMode, locale) in viewports) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
            ),
            child: child!,
          ),
          home: SplashScreen(
            l10n: AppLocalizations(locale),
            onContinue: () {},
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 450));
      expect(tester.takeException(), isNull,
          reason:
              'SplashScreen failed on $size scale=$scale theme=$themeMode locale=$locale');

      // Pump forward past 2.5s mid-load frame as well
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    }

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'Notification tap and HomeWidget deep-link navigate directly to ExamDetail or Calendar',
      (tester) async {
    final store = await tester.runAsync(buildInitializedStore);
    await tester.runAsync(() => store!.enterDemoMode());
    final firstExam = store!.exams.first;

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(PhaseCueApp(store: store, skipSplash: true));
    await tester.pump();

    // 1. Trigger HomeWidget section URI -> switches to Calendar
    store.handleDeepLinkUri(Uri.parse('phasecue://section/calendar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(CalendarScreen), findsOneWidget);

    // 2. Trigger notification tap payload -> opens ExamDetailScreen
    store.handleNotificationPayload(firstExam.id);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(ExamDetailScreen), findsOneWidget);
    expect(find.text(firstExam.name), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() => store.exitDemoMode());
  });
}
