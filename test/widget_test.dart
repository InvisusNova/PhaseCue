import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:phasecue/app.dart';
import 'package:phasecue/core/l10n/app_localizations.dart';
import 'package:phasecue/core/theme/app_colors.dart';
import 'package:phasecue/core/theme/app_theme.dart';
import 'package:phasecue/core/utils/responsive_layout.dart';
import 'package:phasecue/data/db/database_helper.dart';
import 'package:phasecue/data/models/exam.dart';
import 'package:phasecue/data/models/exam_resource.dart';
import 'package:phasecue/data/models/exam_result.dart';
import 'package:phasecue/data/models/exam_stage.dart';
import 'package:phasecue/data/models/local_document.dart';
import 'package:phasecue/data/models/widget_config.dart';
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
import 'package:phasecue/ui/screens/my_exams_screen.dart';
import 'package:phasecue/ui/screens/notes_planner_screen.dart';
import 'package:phasecue/ui/screens/pdf_viewer_screen.dart';
import 'package:phasecue/ui/screens/reminders_screen.dart';
import 'package:phasecue/ui/screens/results_analytics_screen.dart';
import 'package:phasecue/ui/screens/settings_screen.dart';
import 'package:phasecue/ui/screens/splash_screen.dart';
import 'package:phasecue/ui/screens/widget_builder_screen.dart';
import 'package:phasecue/ui/widgets/animated_phasecue_logo.dart';
import 'package:phasecue/ui/widgets/countdown_display.dart';
import 'package:phasecue/ui/widgets/resource_link_dialog.dart';
import 'package:phasecue/ui/widgets/widget_preview_renderer.dart';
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

  testWidgets(
      'P0: ExamFormScreen blocks empty name across later steps, ResultsAnalyticsScreen handles maxScore=0 without NaN, and ResourceLinkDialog switches exams safely',
      (tester) async {
    final store = await tester.runAsync(() async {
      final s = await buildInitializedStore();
      final now = DateTime.now();
      await s.saveExam(
        Exam(id: 'ex_a', name: 'Exam Alpha', createdAt: now, updatedAt: now),
        stages: [
          ExamStage(
            id: 'st_a1',
            examId: 'ex_a',
            title: 'Stage Alpha',
            stageOrder: 0,
            createdAt: now,
          ),
        ],
      );
      await s.saveExam(
        Exam(id: 'ex_b', name: 'Exam Beta', createdAt: now, updatedAt: now),
        stages: [
          ExamStage(
            id: 'st_b1',
            examId: 'ex_b',
            title: 'Stage Beta',
            stageOrder: 0,
            createdAt: now,
          ),
        ],
      );
      await s.saveResult(ExamResult(
        id: 'res_zero',
        examId: 'ex_a',
        stageName: 'Mock Zero',
        totalScore: 0,
        maxScore: 0,
        cutoffScore: 0,
        createdAt: now,
      ));
      return s;
    });

    // 1. ExamFormScreen rejects empty name even when user taps Save on Step 2+
    await tester.pumpWidget(
      ChangeNotifierProvider<PhaseCueStore>.value(
        value: store!,
        child: MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const ExamFormScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('2  Dates'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(store.exams.length, 2);
    expect(find.text('Please enter an examination name'), findsOneWidget);

    // 2. ResultsAnalyticsScreen renders Analytics tab with maxScore == 0 without NaN crash
    await tester.pumpWidget(
      ChangeNotifierProvider<PhaseCueStore>.value(
        value: store,
        child: MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const Scaffold(body: ResultsAnalyticsScreen()),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Analytics'));
    await tester.pump();
    expect(tester.takeException(), isNull);

    // 3. ResourceLinkDialog switching Exam after selecting Stage does not crash
    await tester.pumpWidget(
      ChangeNotifierProvider<PhaseCueStore>.value(
        value: store,
        child: MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showResourceLinkDialog(
                    ctx,
                    examId: 'ex_a',
                    initialStageId: 'st_a1',
                  ),
                  child: const Text('Open Link Dialog'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Open Link Dialog'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exam Alpha').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exam Beta').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'P1 regression checks: CountdownRing formats & elapsed, WidgetPreview, MyExams reset, ExamForm fields, Documents CTA',
      (WidgetTester tester) async {
    const l10n = AppLocalizations(Locale('en'));
    final now = DateTime.now();

    // 1. LiveCountdownRing respects non-4-box formats & hides elapsed 00 boxes
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: LiveCountdownRing(
            targetDate: now.add(const Duration(days: 5, hours: 3)),
            l10n: l10n,
            format: 'days',
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Days'), findsOneWidget);
    expect(find.text('Hours'), findsNothing);
    expect(find.text('Seconds'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: LiveCountdownRing(
            targetDate: now.subtract(const Duration(seconds: 2)),
            l10n: l10n,
            format: 'daysHoursMinutesSeconds',
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Hours'), findsNothing);
    expect(find.text('Seconds'), findsNothing);

    // 2. WidgetPreviewRenderer: Past exam shows Passed, +1 day shows singular 'Day Left',
    // and examStatusSummary excludes archived & includes tentative in Upcoming.
    final pastExam = Exam(
      id: 'ex_past',
      name: 'Past Exam',
      examDate: now.subtract(const Duration(days: 4)),
      status: 'completed',
      createdAt: now,
      updatedAt: now,
    );
    final tomorrowExam = Exam(
      id: 'ex_tmrw',
      name: 'Tomorrow Exam',
      examDate: DateTime(now.year, now.month, now.day + 1, 10, 0),
      status: 'tentative',
      createdAt: now,
      updatedAt: now,
    );
    final archivedUpcoming = Exam(
      id: 'ex_arch',
      name: 'Archived Upcoming',
      examDate: now.add(const Duration(days: 20)),
      status: 'upcoming',
      isArchived: true,
      createdAt: now,
      updatedAt: now,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Column(
            children: [
              WidgetPreviewRenderer(
                config: WidgetConfig(
                  id: 'w_past',
                  widgetType: 'singleCountdown',
                  title: 'Past Widget',
                  examIds: const ['ex_past'],
                  createdAt: now,
                  updatedAt: now,
                ),
                allExams: [pastExam],
                top5Exams: const [],
                stagesByExam: const {},
                l10n: l10n,
              ),
              WidgetPreviewRenderer(
                config: WidgetConfig(
                  id: 'w_tmrw',
                  widgetType: 'singleCountdown',
                  title: 'Tomorrow Widget',
                  examIds: const ['ex_tmrw'],
                  createdAt: now,
                  updatedAt: now,
                ),
                allExams: [tomorrowExam],
                top5Exams: [tomorrowExam],
                stagesByExam: const {},
                l10n: l10n,
              ),
              WidgetPreviewRenderer(
                config: WidgetConfig(
                  id: 'w_sum',
                  widgetType: 'examStatusSummary',
                  title: 'Status Summary',
                  createdAt: now,
                  updatedAt: now,
                ),
                allExams: [tomorrowExam, archivedUpcoming],
                top5Exams: [tomorrowExam],
                stagesByExam: const {},
                l10n: l10n,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Passed'), findsOneWidget);
    expect(find.text('-4'), findsNothing);
    expect(find.text('Day Left'), findsOneWidget);
    expect(find.text('Days Left'), findsNothing);
    // Active total = 1, Upcoming = 1 (tentative counted, archived excluded)
    expect(find.text('1'), findsAtLeastNWidgets(2));

    // Setup store for screen tests
    PhaseCueStore? store;
    await tester.runAsync(() async {
      final s = await buildInitializedStore();
      await s.saveExam(
        Exam(
          id: 'ex_p1',
          name: 'Exam Alpha',
          examDate: now.add(const Duration(days: 15)),
          createdAt: now,
          updatedAt: now,
        ),
      );
      await s.saveResource(
        ExamResource(
          id: 'res_p1',
          examId: 'ex_p1',
          title: 'Official PDF Link',
          resourceType: 'officialNotificationPdf',
          sourceProvider: 'govPortal',
          url: 'https://upsc.gov.in/notice.pdf',
          dateAdded: now,
        ),
      );
      store = s;
    });

    // 3. ExamFormScreen custom field delete removes first item cleanly without controller shift
    await tester.pumpWidget(
      ChangeNotifierProvider<PhaseCueStore>.value(
        value: store!,
        child: MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const ExamFormScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('4  Other'));
    await tester.pump();
    final addCustomBtn = find.text('Add Custom Field');
    await tester.ensureVisible(addCustomBtn);
    await tester.tap(addCustomBtn);
    await tester.pump();
    await tester.ensureVisible(addCustomBtn);
    await tester.tap(addCustomBtn);
    await tester.pump();
    final keyFields = find.widgetWithText(TextFormField, 'Field Name');
    expect(keyFields, findsNWidgets(2));
    await tester.enterText(keyFields.at(0), 'FirstKey');
    await tester.enterText(keyFields.at(1), 'SecondKey');
    final firstDelete = find.byIcon(Icons.delete_outline_rounded).first;
    await tester.ensureVisible(firstDelete);
    await tester.pumpAndSettle();
    await tester.tap(firstDelete);
    await tester.pump();
    expect(find.text('FirstKey'), findsNothing);
    expect(find.text('SecondKey'), findsOneWidget);

    // 4. DocumentsScreen keeps Add Resource Link button available when resources exist
    await tester.pumpWidget(
      ChangeNotifierProvider<PhaseCueStore>.value(
        value: store!,
        child: MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const Scaffold(body: DocumentsScreen()),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.textContaining('Official Links & Resources'));
    await tester.pumpAndSettle();
    expect(find.text('Official PDF Link'), findsOneWidget);
    expect(find.text('Add Resource Link'), findsOneWidget);

    // 5. MyExamsScreen shows Reset Filters CTA on empty filter results and restores exams
    await tester.pumpWidget(
      ChangeNotifierProvider<PhaseCueStore>.value(
        value: store!,
        child: MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: MyExamsScreen(
              onOpenExam: (_) {},
              onAddExam: () {},
              onEditExam: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Exam Alpha'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'zzzz_nomatch');
    await tester.pump();
    expect(find.text('Exam Alpha'), findsNothing);
    expect(find.text('Reset Filters'), findsOneWidget);
    await tester.ensureVisible(find.text('Reset Filters'));
    await tester.tap(find.text('Reset Filters'));
    await tester.pump();
    expect(find.text('Exam Alpha'), findsOneWidget);
  });

  testWidgets(
      'P2 regression checks: Light contrast tokens, 320dp dialogWidth, 1.3x Hindi MyExams/Documents/ExamDetail',
      (WidgetTester tester) async {
    final lightTheme = AppTheme.light();
    expect(lightTheme.chipTheme.secondaryLabelStyle?.color, AppColors.white);
    expect(lightTheme.colorScheme.secondary, AppColors.warmGoldDark);

    PhaseCueStore? store;
    await tester.runAsync(() async {
      final s = await buildInitializedStore();
      await s.setLocaleCode('hi');
      await s.setThemePreference('light');
      final now = DateTime.now();
      await s.saveExam(
        Exam(
          id: 'ex_p2',
          name: 'Civil Services Prelims',
          category: 'UPSC',
          examType: 'Preliminary (Tier I)',
          examDate: now.add(const Duration(days: 12)),
          createdAt: now,
          updatedAt: now,
        ),
      );
      store = s;
    });

    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    double? dialogW320;
    await tester.pumpWidget(
      ChangeNotifierProvider<PhaseCueStore>.value(
        value: store!,
        child: MaterialApp(
          theme: lightTheme,
          locale: const Locale('hi'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (ctx, child) => MediaQuery(
            data: MediaQuery.of(ctx)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: Builder(builder: (ctx) {
            dialogW320 = ResponsiveLayout.dialogWidth(ctx, max: 460);
            return Scaffold(
              body: MyExamsScreen(
                onOpenExam: (_) {},
                onAddExam: () {},
                onEditExam: (_) {},
              ),
            );
          }),
        ),
      ),
    );
    await tester.pump();
    expect(dialogW320, lessThanOrEqualTo(192.0));
    expect(find.textContaining('यूपीएससी'), findsWidgets);
    expect(tester.takeException(), isNull);

    // DocumentsScreen at 420dp Hindi (TabBar scrollable < 520dp avoids clipping)
    tester.view.physicalSize = const Size(420, 740);
    await tester.pumpWidget(
      ChangeNotifierProvider<PhaseCueStore>.value(
        value: store!,
        child: MaterialApp(
          theme: lightTheme,
          locale: const Locale('hi'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (ctx, child) => MediaQuery(
            data: MediaQuery.of(ctx)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: const ExamDetailScreen(examId: 'ex_p2'),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('यूपीएससी'), findsOneWidget);
    expect(find.text('प्रारंभिक परीक्षा (टियर I)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'P3: PdfViewerScreen handles missing files and non-inline external fallback cleanly',
      (WidgetTester tester) async {
    PhaseCueStore? store;
    late String txtPath;
    await tester.runAsync(() async {
      store = await buildInitializedStore();
      final f = File(p.join(tempDir.path, 'study_notes.txt'));
      await f.writeAsString('Offline Exam Notes');
      txtPath = f.path;
    });

    final now = DateTime.now();
    final missingDoc = LocalDocument(
      id: 'doc_missing',
      examId: '',
      title: 'Missing Admit Card',
      category: 'admitCard',
      fileName: 'missing_admit.pdf',
      filePath: p.join(tempDir.path, 'does_not_exist.pdf'),
      mimeType: 'application/pdf',
      createdAt: now,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<PhaseCueStore>.value(
        value: store!,
        child: MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: PdfViewerScreen(document: missingDoc),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(find.text('Missing Admit Card'), findsOneWidget);
    expect(find.text('Unavailable'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final txtDoc = LocalDocument(
      id: 'doc_txt',
      examId: '',
      title: 'Revision Outline',
      category: 'notes',
      fileName: 'study_notes.txt',
      filePath: txtPath,
      mimeType: 'text/plain',
      createdAt: now,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<PhaseCueStore>.value(
        value: store!,
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: PdfViewerScreen(document: txtDoc),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(find.text('study_notes.txt'), findsOneWidget);
    expect(find.text('Open in External App'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'P3: Secondary screens (Notes, Reminders, Calendar, Results, Widget Builder) persist create/duplicate/delete via UI',
      (WidgetTester tester) async {
    PhaseCueStore? store;
    await tester.runAsync(() async {
      final s = await buildInitializedStore();
      final now = DateTime.now();
      await s.saveExam(
        Exam(
          id: 'ex_ui_crud',
          name: 'GATE CS 2027',
          category: 'Entrance Exam',
          examType: 'Single Stage CBT',
          examDate: now.add(const Duration(days: 20)),
          createdAt: now,
          updatedAt: now,
        ),
      );
      store = s;
    });

    Widget wrapScreen(Widget child) => ChangeNotifierProvider<PhaseCueStore>.value(
          value: store!,
          child: MaterialApp(
            theme: AppTheme.dark(),
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Scaffold(body: child),
          ),
        );

    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    Future<void> tapAsync(Finder finder) async {
      await tester.tap(finder);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 120)),
      );
      await tester.pumpAndSettle();
    }

    // 1. NotesPlannerScreen: add note, verify persisted, delete with confirmation
    await tester.pumpWidget(wrapScreen(const NotesPlannerScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Note'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Note Title'),
      'Algorithms Revision',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Note Content'),
      'Graph & DP practice',
    );
    await tapAsync(find.text('Save'));
    expect(store!.notes.length, 1);
    expect(store!.notes.first.title, 'Algorithms Revision');
    expect(find.text('Algorithms Revision'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
    await tester.pumpAndSettle();
    await tapAsync(find.text('Delete'));
    expect(store!.notes, isEmpty);

    // 2. RemindersScreen: add reminder -> creates reminder + NotificationHistory status badge, and send test alert
    await tester.pumpWidget(wrapScreen(const RemindersScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Reminder'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Reminder Title'),
      'Download GATE Hall Ticket',
    );
    await tapAsync(find.text('Save'));
    expect(store!.reminders.length, 1);
    expect(store!.reminders.first.title, 'Download GATE Hall Ticket');
    expect(store!.notificationHistory.isNotEmpty, isTrue);

    await tapAsync(find.text('Send Test Alert'));
    expect(store!.notificationHistory.any((h) => h.status == 'delivered'), isTrue);

    await tester.tap(find.textContaining('History'));
    await tester.pumpAndSettle();
    expect(find.text('Delivered'), findsOneWidget);

    // 3. CalendarScreen: add custom event
    await tester.pumpWidget(wrapScreen(CalendarScreen(onOpenExamId: (_) {})));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Custom Event'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Event Title'),
      'Full Syllabus Mock 1',
    );
    await tapAsync(find.text('Save'));
    expect(store!.calendarEvents.length, 1);
    expect(store!.calendarEvents.first.title, 'Full Syllabus Mock 1');

    // 4. ResultsAnalyticsScreen: add result
    await tester.pumpWidget(wrapScreen(const ResultsAnalyticsScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Add Result'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Stage / Paper Name'),
      'Mock Test Series 1',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Total Score'),
      '78',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Maximum Marks'),
      '100',
    );
    await tapAsync(find.text('Save'));
    expect(store!.results.length, 1);
    expect(store!.results.first.stageName, 'Mock Test Series 1');

    // 5. WidgetBuilderScreen: create widget, duplicate, and delete
    await tester.pumpWidget(wrapScreen(WidgetBuilderScreen(onOpenExam: (_) {})));
    await tester.pumpAndSettle();

    final createBtn = find.text('+ Create Widget');
    await tester.ensureVisible(createBtn);
    await tester.pumpAndSettle();
    await tapAsync(createBtn);
    expect(store!.widgetConfigs.length, 1);

    final dupBtn = find.byIcon(Icons.copy_rounded).first;
    await tester.ensureVisible(dupBtn);
    await tester.pumpAndSettle();
    await tapAsync(dupBtn);
    expect(store!.widgetConfigs.length, 2);

    final delWidgetBtn = find.byIcon(Icons.delete_outline_rounded).first;
    await tester.ensureVisible(delWidgetBtn);
    await tester.pumpAndSettle();
    await tester.tap(delWidgetBtn);
    await tester.pumpAndSettle();
    await tapAsync(find.text('Delete'));
    expect(store!.widgetConfigs.length, 1);
    expect(tester.takeException(), isNull);
  });
}
