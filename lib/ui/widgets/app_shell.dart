import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive_layout.dart';
import '../../data/models/exam.dart';
import '../../state/phasecue_store.dart';
import '../screens/backup_restore_screen.dart';
import '../screens/calendar_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/documents_screen.dart';
import '../screens/exam_detail_screen.dart';
import '../screens/exam_form_screen.dart';
import '../screens/more_hub_screen.dart';
import '../screens/my_exams_screen.dart';
import '../screens/notes_planner_screen.dart';
import '../screens/reminders_screen.dart';
import '../screens/results_analytics_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/widget_builder_screen.dart';
import 'global_search_sheet.dart';
import 'phasecue_logo.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppSection _section = AppSection.dashboard;
  bool _moreHubActive = false;
  bool _sidebarCollapsed = false;
  String _examsFilter = 'all';
  PhaseCueStore? _listenedStore;
  bool _pendingNavScheduled = false;
  final Set<String> _openExamRouteIds = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _consumePendingNavigation();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final store = context.read<PhaseCueStore>();
    if (!identical(_listenedStore, store)) {
      _listenedStore?.removeListener(_schedulePendingNavigation);
      _listenedStore = store;
      _listenedStore!.addListener(_schedulePendingNavigation);
    }
  }

  @override
  void dispose() {
    _listenedStore?.removeListener(_schedulePendingNavigation);
    super.dispose();
  }

  void _schedulePendingNavigation() {
    if (!mounted) return;
    final store = _listenedStore ?? context.read<PhaseCueStore>();
    if (store.isLoading) return;
    if (store.pendingExamId == null && store.pendingSection == null) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.idle) {
      _consumePendingNavigation();
      return;
    }
    if (_pendingNavScheduled) return;
    _pendingNavScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pendingNavScheduled = false;
      _consumePendingNavigation();
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  void _consumePendingNavigation() {
    if (!mounted) return;
    final store = _listenedStore ?? context.read<PhaseCueStore>();
    if (store.isLoading) return;
    if (store.pendingExamId == null && store.pendingSection == null) return;

    final sectionKey = store.consumePendingSection();
    final examId = store.consumePendingExamId();

    if (sectionKey != null) {
      final target = _sectionForKey(sectionKey);
      if (target != null) {
        _navigate(target);
      }
    }
    if (examId != null && store.findExamById(examId) != null) {
      _openExamById(context, examId);
    }
  }

  AppSection? _sectionForKey(String key) {
    switch (key) {
      case 'dashboard':
        return AppSection.dashboard;
      case 'myExams':
      case 'exams':
        return AppSection.myExams;
      case 'addExam':
        return AppSection.addExam;
      case 'calendar':
        return AppSection.calendar;
      case 'reminders':
        return AppSection.reminders;
      case 'documents':
        return AppSection.documents;
      case 'notesPlanner':
      case 'notes':
        return AppSection.notesPlanner;
      case 'resultsAnalytics':
      case 'analytics':
        return AppSection.resultsAnalytics;
      case 'backupRestore':
      case 'backup':
        return AppSection.backupRestore;
      case 'widgets':
        return AppSection.widgets;
      case 'settings':
        return AppSection.settings;
      default:
        return null;
    }
  }

  void _navigate(AppSection target) {
    setState(() {
      _moreHubActive = false;
      _examsFilter = 'all';
      _section = target;
    });
  }

  void _openExamDetail(BuildContext context, Exam exam) {
    _openExamById(context, exam.id);
  }

  void _openExamById(BuildContext context, String examId) {
    if (_openExamRouteIds.contains(examId)) return;
    _openExamRouteIds.add(examId);
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ExamDetailScreen(examId: examId),
      ),
    ).whenComplete(() {
      _openExamRouteIds.remove(examId);
    });
  }

  void _openAddExamModal(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const ExamFormScreen(),
      ),
    );
  }

  void _openGlobalSearch(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => GlobalSearchSheet(
        onOpenExam: (id) => _openExamById(context, id),
        onOpenNotes: () => _navigate(AppSection.notesPlanner),
      ),
    );
  }

  List<(AppSection, IconData, String)> _allNavItems(AppLocalizations l10n) => [
        (
          AppSection.dashboard,
          Icons.dashboard_rounded,
          l10n.tr('navDashboard')
        ),
        (AppSection.myExams, Icons.list_alt_rounded, l10n.tr('navMyExams')),
        (
          AppSection.addExam,
          Icons.add_circle_outline_rounded,
          l10n.tr('navAddExamination')
        ),
        (
          AppSection.calendar,
          Icons.calendar_month_rounded,
          l10n.tr('navCalendar')
        ),
        (
          AppSection.reminders,
          Icons.notifications_none_rounded,
          l10n.tr('navReminders')
        ),
        (
          AppSection.documents,
          Icons.folder_copy_outlined,
          l10n.tr('navDocuments')
        ),
        (
          AppSection.notesPlanner,
          Icons.edit_note_rounded,
          l10n.tr('navNotesPlanner')
        ),
        (
          AppSection.resultsAnalytics,
          Icons.analytics_outlined,
          l10n.tr('navResultsAnalytics')
        ),
        (
          AppSection.backupRestore,
          Icons.backup_outlined,
          l10n.tr('navBackupRestore')
        ),
        (AppSection.widgets, Icons.widgets_outlined, l10n.tr('navWidgets')),
        (AppSection.settings, Icons.settings_outlined, l10n.tr('navSettings')),
      ];

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PhaseCueStore>();
    final l10n = store.l10n;
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 1024;
    final isTabletOrLandscapeRail = width >= 600 && width < 1024;
    final isCompactMobile = !isDesktop && !isTabletOrLandscapeRail;
    final smallPhone = width < 380;

    if (!isCompactMobile && _moreHubActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _moreHubActive) {
          setState(() => _moreHubActive = false);
        }
      });
    }

    final body = store.isLoading
        ? const Center(child: CircularProgressIndicator())
        : _buildBody(context, store, isCompactMobile: isCompactMobile);

    if (isDesktop || isTabletOrLandscapeRail) {
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              if (store.isDemoMode) _DemoBanner(store: store, l10n: l10n),
              Expanded(
                child: Row(
                  children: [
                    if (isDesktop)
                      _DesktopSidebar(
                        collapsed: _sidebarCollapsed,
                        current: _section,
                        l10n: l10n,
                        navItems: _allNavItems(l10n),
                        onToggleCollapse: () => setState(
                            () => _sidebarCollapsed = !_sidebarCollapsed),
                        onSelect: _navigate,
                      )
                    else
                      _TabletNavigationRail(
                        key: const ValueKey<String>('tablet_nav_rail'),
                        current: _section,
                        navItems: _allNavItems(l10n),
                        onSelect: _navigate,
                      ),
                    Expanded(
                      child: Column(
                        children: [
                          _AdaptiveTopBar(
                            title: _titleForSection(_section, l10n),
                            store: store,
                            l10n: l10n,
                            compact: isTabletOrLandscapeRail,
                            onSearch: () => _openGlobalSearch(context),
                            onBell: () => _navigate(AppSection.reminders),
                          ),
                          Expanded(child: body),
                        ],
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

    // Mobile Bottom-Nav Shell (<600dp)
    final mobileIndex = _mobileNavIndex();
    final canPopShell = !_moreHubActive && _section == AppSection.dashboard;
    return PopScope(
      canPop: canPopShell,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_moreHubActive) {
          setState(() => _moreHubActive = false);
        } else if (_section != AppSection.dashboard) {
          if (_isPrimaryMobileTab()) {
            _navigate(AppSection.dashboard);
          } else {
            setState(() => _moreHubActive = true);
          }
        }
      },
      child: Scaffold(
      appBar: AppBar(
        titleSpacing: smallPhone ? 10 : 16,
        title: _moreHubActive || _section != AppSection.dashboard
            ? Text(
                _moreHubActive
                    ? l10n.tr('navMore')
                    : _titleForSection(_section, l10n),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              )
            : PhaseCueLogo(
                size: smallPhone ? 26 : 30,
                fontSize: smallPhone ? 17 : 19,
              ),
        leading: (_section != AppSection.dashboard && !_isPrimaryMobileTab())
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => setState(() => _moreHubActive = true),
              )
            : null,
        actions: [
          IconButton(
            visualDensity:
                smallPhone ? VisualDensity.compact : VisualDensity.standard,
            tooltip: l10n.tr('globalSearchTitle'),
            icon: const Icon(Icons.search_rounded),
            onPressed: () => _openGlobalSearch(context),
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                visualDensity: smallPhone
                    ? VisualDensity.compact
                    : VisualDensity.standard,
                tooltip: l10n.tr('navReminders'),
                icon: const Icon(Icons.notifications_none_rounded),
                onPressed: () => _navigate(AppSection.reminders),
              ),
              if (store.todaysReminders.isNotEmpty)
                Positioned(
                  right: smallPhone ? 6 : 10,
                  top: smallPhone ? 6 : 10,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.gold,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: EdgeInsets.only(right: smallPhone ? 6 : 10),
            child: ActionChip(
              visualDensity: VisualDensity.compact,
              labelPadding: EdgeInsets.symmetric(
                  horizontal: smallPhone ? 4 : 6, vertical: 0),
              label: Text(
                l10n.tr('switchLocaleShort'),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 11.5),
              ),
              onPressed: () =>
                  store.setLocaleCode(l10n.isHindi ? 'en' : 'hi'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (store.isDemoMode) _DemoBanner(store: store, l10n: l10n),
          Expanded(child: body),
        ],
      ),
      bottomNavigationBar: _MobileBottomNav(
        selectedIndex: mobileIndex,
        l10n: l10n,
        compact: smallPhone,
        onTap: (idx) {
          if (idx == 0) {
            _navigate(AppSection.dashboard);
          } else if (idx == 1) {
            _navigate(AppSection.myExams);
          } else if (idx == 2) {
            if (_section == AppSection.addExam && !_moreHubActive) {
              return;
            }
            _openAddExamModal(context);
          } else if (idx == 3) {
            _navigate(AppSection.calendar);
          } else if (idx == 4) {
            setState(() => _moreHubActive = true);
          }
        },
      ),
      ),
    );
  }

  bool _isPrimaryMobileTab() {
    return _section == AppSection.dashboard ||
        _section == AppSection.myExams ||
        _section == AppSection.calendar ||
        _moreHubActive;
  }

  int _mobileNavIndex() {
    if (_moreHubActive) return 4;
    switch (_section) {
      case AppSection.dashboard:
        return 0;
      case AppSection.myExams:
        return 1;
      case AppSection.addExam:
        return 2;
      case AppSection.calendar:
        return 3;
      default:
        return 4;
    }
  }

  Widget _buildBody(
    BuildContext context,
    PhaseCueStore store, {
    required bool isCompactMobile,
  }) {
    if (_moreHubActive && isCompactMobile) {
      return MoreHubScreen(onNavigate: _navigate);
    }

    switch (_section) {
      case AppSection.dashboard:
        return DashboardScreen(
          onNavigate: _navigate,
          onOpenExamsWithFilter: (status) {
            setState(() {
              _examsFilter = status;
              _moreHubActive = false;
              _section = AppSection.myExams;
            });
          },
          onOpenExamDetail: (exam) => _openExamDetail(context, exam),
          onAddExam: () => _openAddExamModal(context),
        );
      case AppSection.myExams:
        return MyExamsScreen(
          initialFilter: _examsFilter,
          onOpenExam: (exam) => _openExamDetail(context, exam),
          onAddExam: () => _openAddExamModal(context),
          onEditExam: (exam) {
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => ExamFormScreen(
                  existingExam: exam,
                  existingStages: store.stagesForExam(exam.id),
                ),
              ),
            );
          },
        );
      case AppSection.addExam:
        return ExamFormScreen(
          embeddedInShell: true,
          onSaved: (_) => _navigate(AppSection.myExams),
        );
      case AppSection.calendar:
        return CalendarScreen(
          onOpenExamId: (id) => _openExamById(context, id),
        );
      case AppSection.reminders:
        return const RemindersScreen();
      case AppSection.documents:
        return const DocumentsScreen();
      case AppSection.notesPlanner:
        return const NotesPlannerScreen();
      case AppSection.resultsAnalytics:
        return const ResultsAnalyticsScreen();
      case AppSection.backupRestore:
        return const BackupRestoreScreen();
      case AppSection.widgets:
        return WidgetBuilderScreen(
          onOpenExam: (exam) => _openExamDetail(context, exam),
        );
      case AppSection.settings:
        return SettingsScreen(onNavigate: _navigate);
    }
  }

  String _titleForSection(AppSection s, AppLocalizations l10n) {
    switch (s) {
      case AppSection.dashboard:
        return l10n.tr('navDashboard');
      case AppSection.myExams:
        return l10n.tr('navMyExams');
      case AppSection.addExam:
        return l10n.tr('navAddExamination');
      case AppSection.calendar:
        return l10n.tr('navCalendar');
      case AppSection.reminders:
        return l10n.tr('navReminders');
      case AppSection.documents:
        return l10n.tr('navDocuments');
      case AppSection.notesPlanner:
        return l10n.tr('navNotesPlanner');
      case AppSection.resultsAnalytics:
        return l10n.tr('navResultsAnalytics');
      case AppSection.backupRestore:
        return l10n.tr('navBackupRestore');
      case AppSection.widgets:
        return l10n.tr('navWidgets');
      case AppSection.settings:
        return l10n.tr('navSettings');
    }
  }
}

class _DemoBanner extends StatelessWidget {
  const _DemoBanner({required this.store, required this.l10n});

  final PhaseCueStore store;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final goldFg = context.pcGoldText;
    return Material(
      color: AppColors.gold.withValues(alpha: context.isDark ? 0.18 : 0.14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          children: [
            Icon(Icons.science_outlined, size: 17, color: goldFg),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.tr('demoModeBanner'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: goldFg,
                ),
              ),
            ),
            TextButton(
              onPressed: () => store.exitDemoMode(),
              child: Text(
                l10n.tr('exitDemoMode'),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: goldFg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabletNavigationRail extends StatelessWidget {
  const _TabletNavigationRail({
    super.key,
    required this.current,
    required this.navItems,
    required this.onSelect,
  });

  final AppSection current;
  final List<(AppSection, IconData, String)> navItems;
  final void Function(AppSection section) onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 78,
      decoration: BoxDecoration(
        color: context.pcSurface,
        border: Border(right: BorderSide(color: context.pcBorder)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          const PhaseCueLogo(size: 32, showText: false),
          const SizedBox(height: 10),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              children: navItems.map((item) {
                final active = current == item.$1;
                return Tooltip(
                  message: item.$3,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Material(
                      color: active
                          ? AppColors.royalPurple.withValues(alpha: 0.25)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => onSelect(item.$1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: active
                                ? Border.all(
                                    color: AppColors.electricViolet
                                        .withValues(alpha: 0.55))
                                : null,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                item.$2,
                                size: 21,
                                color: active
                                    ? context.pcAccentText
                                    : context.pcTextSecondary,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item.$3,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: active
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: active
                                      ? context.pcTextPrimary
                                      : context.pcTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  const _DesktopSidebar({
    required this.collapsed,
    required this.current,
    required this.l10n,
    required this.navItems,
    required this.onToggleCollapse,
    required this.onSelect,
  });

  final bool collapsed;
  final AppSection current;
  final AppLocalizations l10n;
  final List<(AppSection, IconData, String)> navItems;
  final VoidCallback onToggleCollapse;
  final void Function(AppSection section) onSelect;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: collapsed ? 76 : 248,
      decoration: BoxDecoration(
        color: context.pcSurface,
        border: Border(right: BorderSide(color: context.pcBorder)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 16, 10, 14),
            child: Row(
              children: [
                if (!collapsed)
                  const Expanded(child: PhaseCueLogo(size: 32, fontSize: 19))
                else
                  const PhaseCueLogo(size: 30, showText: false),
                IconButton(
                  key: const ValueKey<String>('sidebar_toggle_btn'),
                  tooltip: collapsed
                      ? l10n.tr('expandSidebar')
                      : l10n.tr('collapseSidebar'),
                  icon: Icon(
                    collapsed
                        ? Icons.chevron_right_rounded
                        : Icons.chevron_left_rounded,
                  ),
                  onPressed: onToggleCollapse,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: navItems.map((item) {
                final active = current == item.$1;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Material(
                    color: active
                        ? AppColors.royalPurple.withValues(alpha: 0.25)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => onSelect(item.$1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: active
                              ? Border.all(
                                  color: AppColors.electricViolet
                                      .withValues(alpha: 0.55))
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: collapsed
                              ? MainAxisAlignment.center
                              : MainAxisAlignment.start,
                          children: [
                            Icon(
                              item.$2,
                              size: 20,
                              color: active
                                  ? context.pcAccentText
                                  : context.pcTextSecondary,
                            ),
                            if (!collapsed) ...[
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  item.$3,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: active
                                        ? context.pcTextPrimary
                                        : context.pcTextSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdaptiveTopBar extends StatelessWidget {
  const _AdaptiveTopBar({
    required this.title,
    required this.store,
    required this.l10n,
    required this.compact,
    required this.onSearch,
    required this.onBell,
  });

  final String title;
  final PhaseCueStore store;
  final AppLocalizations l10n;
  final bool compact;
  final VoidCallback onSearch;
  final VoidCallback onBell;

  @override
  Widget build(BuildContext context) {
    final hPad = ResponsiveLayout.horizontalPadding(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 6),
      decoration: BoxDecoration(
        color: context.pcSurface.withValues(alpha: 0.72),
        border: Border(bottom: BorderSide(color: context.pcBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(width: 12),
          if (compact)
            IconButton(
              tooltip: l10n.tr('globalSearchTitle'),
              icon: const Icon(Icons.search_rounded),
              onPressed: onSearch,
            )
          else
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280, minWidth: 130),
                child: InkWell(
                  onTap: onSearch,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: context.pcCard,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.pcBorder),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.search_rounded,
                            size: 18, color: context.pcTextSecondary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.tr('searchExamsHint'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: context.pcTextSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(width: 8),
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: l10n.tr('navReminders'),
                icon: const Icon(Icons.notifications_none_rounded),
                onPressed: onBell,
              ),
              if (store.todaysReminders.isNotEmpty)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.gold,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
          ActionChip(
            label: Text(
              l10n.tr('switchLocaleLabel'),
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
            onPressed: () =>
                store.setLocaleCode(l10n.isHindi ? 'en' : 'hi'),
          ),
          const SizedBox(width: 6),
          IconButton(
            tooltip: l10n.tr('appearance'),
            icon: Icon(context.isDark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined),
            onPressed: () => store.setThemePreference(
                context.isDark ? 'light' : 'dark'),
          ),
        ],
      ),
    );
  }
}

class _MobileBottomNav extends StatelessWidget {
  const _MobileBottomNav({
    required this.selectedIndex,
    required this.l10n,
    required this.compact,
    required this.onTap,
  });

  final int selectedIndex;
  final AppLocalizations l10n;
  final bool compact;
  final void Function(int index) onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.pcSurface,
        border: Border(top: BorderSide(color: context.pcBorder)),
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: compact ? 58 : 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                label: l10n.tr('navHome'),
                selected: selectedIndex == 0,
                compact: compact,
                onTap: () => onTap(0),
              ),
              _NavItem(
                icon: Icons.fact_check_outlined,
                label: l10n.tr('navMyExams'),
                selected: selectedIndex == 1,
                compact: compact,
                onTap: () => onTap(1),
              ),
              Expanded(
                child: Center(
                  heightFactor: 1.0,
                  child: InkWell(
                    onTap: () => onTap(2),
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      width: compact ? 42 : 48,
                      height: compact ? 42 : 48,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.royalPurple.withValues(alpha: 0.45),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        color: AppColors.white,
                        size: compact ? 24 : 28,
                      ),
                    ),
                  ),
                ),
              ),
              _NavItem(
                icon: Icons.calendar_month_rounded,
                label: l10n.tr('navCalendar'),
                selected: selectedIndex == 3,
                compact: compact,
                onTap: () => onTap(3),
              ),
              _NavItem(
                icon: Icons.grid_view_rounded,
                label: l10n.tr('navMore'),
                selected: selectedIndex == 4,
                compact: compact,
                onTap: () => onTap(4),
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? context.pcPrimary : context.pcTextSecondary;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: compact ? 20 : 22, color: color),
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compact ? 9.5 : 10.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
