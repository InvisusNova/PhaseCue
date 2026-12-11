import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../core/l10n/app_localizations.dart';
import '../data/models/exam.dart';
import '../data/models/reminder_item.dart';

/// Cross-platform local notification & reminder scheduler for PhaseCue.
/// Respects OS permission boundaries and scheduling constraints.
class NotificationService {
  NotificationService({this.testMode = false});

  final bool testMode;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  void Function(String? payload)? _onSelectNotification;

  /// True when the host OS supports scheduled background reminders.
  bool get supportsScheduledNotifications =>
      testMode || (!kIsWeb && !Platform.isLinux);

  /// True on Linux where the plugin supports instant alerts but not scheduled timers.
  bool get isLinuxLimited => !kIsWeb && Platform.isLinux;

  Future<void> initialize({
    void Function(String? payload)? onSelectNotification,
  }) async {
    if (onSelectNotification != null) {
      _onSelectNotification = onSelectNotification;
    }
    if (_initialized) return;
    tz.initializeTimeZones();
    if (!testMode && !kIsWeb) {
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }
    }

    if (testMode || kIsWeb) {
      _initialized = true;
      return;
    }

    const androidSettings =
        AndroidInitializationSettings('ic_stat_phasecue');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const linuxSettings = LinuxInitializationSettings(
      defaultActionName: 'Open PhaseCue',
    );
    const windowsSettings = WindowsInitializationSettings(
      appName: 'PhaseCue',
      appUserModelId: 'com.phasecue.PhaseCue',
      guid: 'd9e4d3a1-6b4e-4b3a-9c5d-8e7b1a2c3d4f',
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
      linux: linuxSettings,
      windows: windowsSettings,
    );

    try {
      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (resp) {
          _onSelectNotification?.call(resp.payload);
        },
      );
      _initialized = true;
    } catch (_) {
      // Ignore platform initialization issues on unsupported desktop shells.
    }
  }

  /// Returns payload if the app was cold-launched by tapping a local notification.
  Future<String?> getLaunchPayload() async {
    if (testMode || kIsWeb) return null;
    await initialize();
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details?.didNotificationLaunchApp == true) {
        return details?.notificationResponse?.payload;
      }
    } catch (_) {}
    return null;
  }

  Future<bool> requestPermissions() async {
    if (testMode || kIsWeb) return true;
    await initialize();
    try {
      if (Platform.isAndroid) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final granted = await androidImpl?.requestNotificationsPermission();
        await androidImpl?.requestExactAlarmsPermission();
        return granted ?? false;
      }
      if (Platform.isIOS) {
        final iosImpl = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        return await iosImpl?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      if (Platform.isMacOS) {
        final macImpl = _plugin.resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin>();
        return await macImpl?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  NotificationDetails _details(AppLocalizations l10n) {
    final channelName = l10n.isHindi
        ? 'परीक्षा अनुस्मारक और समयसीमा'
        : 'Exam Reminders & Deadlines';
    final channelDesc = l10n.isHindi
        ? 'PhaseCue ऑफ़लाइन परीक्षा अलर्ट और चरण समयसीमा'
        : 'PhaseCue offline examination alerts and stage deadlines';

    return NotificationDetails(
      android: AndroidNotificationDetails(
        'phasecue_reminders',
        channelName,
        channelDescription: channelDesc,
        importance: Importance.high,
        priority: Priority.high,
        icon: 'ic_stat_phasecue',
        color: const Color(0xFF965CFF),
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
      macOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
      linux: const LinuxNotificationDetails(),
      windows: const WindowsNotificationDetails(),
    );
  }

  Future<void> showInstantAlert({
    required int id,
    required String title,
    required String body,
    required AppLocalizations l10n,
    String? payload,
  }) async {
    if (testMode || kIsWeb) return;
    await initialize();
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _details(l10n),
        payload: payload,
      );
    } catch (_) {}
  }

  /// Schedules or cancels a localized reminder notification based on OS capabilities.
  /// Returns `true` if a future reminder was scheduled with the OS scheduler.
  Future<bool> syncReminder({
    required ReminderItem reminder,
    Exam? exam,
    required AppLocalizations l10n,
  }) async {
    if (testMode || kIsWeb) return reminder.isEnabled && !reminder.scheduledAt.isBefore(DateTime.now());
    await initialize();

    try {
      await _plugin.cancel(id: reminder.notificationId);
    } catch (_) {}

    if (!reminder.isEnabled) return false;
    if (reminder.scheduledAt.isBefore(DateTime.now())) return false;

    // Linux does not expose a native scheduled notification daemon in the plugin.
    if (Platform.isLinux) return false;

    final title = exam != null ? '${exam.name} • ${reminder.title}' : reminder.title;
    final catLabel = l10n.reminderCategoryLabel(reminder.category);
    final body = reminder.notes.isNotEmpty
        ? '$catLabel — ${reminder.notes}'
        : '$catLabel (${l10n.tr('offlineModeBadge')})';

    final scheduledTz = tz.TZDateTime.from(reminder.scheduledAt, tz.local);

    var scheduleMode = AndroidScheduleMode.inexactAllowWhileIdle;
    if (Platform.isAndroid) {
      try {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final canExact =
            await androidImpl?.canScheduleExactNotifications() ?? false;
        if (canExact) {
          scheduleMode = AndroidScheduleMode.exactAllowWhileIdle;
        }
      } catch (_) {}
    }

    try {
      await _plugin.zonedSchedule(
        id: reminder.notificationId,
        title: title,
        body: body,
        scheduledDate: scheduledTz,
        notificationDetails: _details(l10n),
        androidScheduleMode: scheduleMode,
        payload: reminder.examId,
      );
      return true;
    } catch (_) {
      if (scheduleMode == AndroidScheduleMode.exactAllowWhileIdle) {
        try {
          await _plugin.zonedSchedule(
            id: reminder.notificationId,
            title: title,
            body: body,
            scheduledDate: scheduledTz,
            notificationDetails: _details(l10n),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            payload: reminder.examId,
          );
          return true;
        } catch (_) {}
      }
      return false;
    }
  }

  Future<void> cancelReminder(int notificationId) async {
    if (testMode || kIsWeb) return;
    await initialize();
    try {
      await _plugin.cancel(id: notificationId);
    } catch (_) {}
  }

  Future<void> cancelAllReminders(List<ReminderItem> reminders) async {
    if (testMode || kIsWeb) return;
    for (final r in reminders) {
      await cancelReminder(r.notificationId);
    }
  }

  Future<void> rescheduleAll({
    required List<ReminderItem> reminders,
    required Map<String, Exam> examById,
    required AppLocalizations l10n,
  }) async {
    if (testMode || kIsWeb) return;
    for (final r in reminders) {
      await syncReminder(
        reminder: r,
        exam: examById[r.examId],
        l10n: l10n,
      );
    }
  }
}
