/// Local notification delivery (Phase 12).
///
/// [NotificationService] is the boundary: the app builds a pure
/// [ReminderPlan] (reminder_plan.dart) and calls [applyPlan] on
/// start and after data changes. The real implementation uses
/// flutter_local_notifications; tests use [FakeNotificationService].
///
/// Platform notes:
/// * Android 13+ needs the POST_NOTIFICATIONS runtime permission —
///   [requestPermission] asks; denial is graceful (scheduling still
///   happens, the OS simply does not display). No crash either way.
/// * Exact alarms are Play-policy restricted, so scheduling uses
///   [AndroidScheduleMode.inexactAllowWhileIdle]: reminders land at
///   roughly 09:00, which is all a due-date reminder needs, and no
///   SCHEDULE_EXACT_ALARM / USE_EXACT_ALARM permission is declared.
/// * iOS permission is NOT requested at initialize time
///   (request*Permission: false); it is requested through
///   [requestPermission] when the first reminder exists or the user
///   turns a notification toggle on.
/// * Immediate (budget/goal) alerts are shown once per deterministic
///   id; shown ids persist in SharedPreferences so an alert does not
///   repeat on every app open. The stored list is capped.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../app/strings.dart';
import '../../core/app_state.dart';
import 'reminder_plan.dart';

/// Phase 14: payload of a tapped notification ('commitment:id'
/// etc.), set by the plugin callback / launch details. The app
/// shell listens and opens the matching confirm dialog/screen.
final ValueNotifier<String?> notificationTapPayload = ValueNotifier(null);

abstract interface class NotificationService {
  /// Replaces all pending scheduled notifications with
  /// [ReminderPlan.scheduled] and shows each
  /// [ReminderPlan.immediate] item that has not been shown before.
  /// Never throws: notification failure must not break the app.
  Future<void> applyPlan(ReminderPlan plan);

  /// Asks the OS for notification permission (Android 13+
  /// POST_NOTIFICATIONS / iOS alert+sound+badge). Returns whether
  /// permission is granted. Safe to call repeatedly: the OS only
  /// shows its dialog while the user can still change their mind.
  Future<bool> requestPermission();
}

/// Real service. [prefs] may be null (tests / early startup): shown
/// immediate ids then only dedup within the session.
class LocalNotificationService implements NotificationService {
  LocalNotificationService({this._prefs});

  final SharedPreferences? _prefs;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String _shownIdsKey = 'notifications_shown_immediate_v1';
  static const int _maxShownIds = 200;

  bool _initialized = false;
  bool _unavailable = false;
  final Set<int> _shownThisSession = {};

  /// Khata commitment reminders carry one-tap actions (Android;
  /// iOS shows the notification and tap opens the confirm dialog).
  static NotificationDetails _detailsFor(PlannedNotification item) {
    if (!item.payload.startsWith('commitment:')) return _details;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'reminders',
        tr('Reminders'),
        channelDescription: tr('Bill, ledger, budget and goal reminders'),
        importance: Importance.high,
        priority: Priority.high,
        actions: [
          AndroidNotificationAction(
            'mark_paid',
            tr('Mark paid ✅'),
            showsUserInterface: true,
          ),
          AndroidNotificationAction(
            'remind_tomorrow',
            tr('Remind me tomorrow'),
            showsUserInterface: true,
          ),
        ],
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentList: true,
        presentSound: true,
      ),
    );
  }

  static NotificationDetails get _details => NotificationDetails(
    android: AndroidNotificationDetails(
      'reminders',
      tr('Reminders'),
      channelDescription: tr('Bill, ledger, budget and goal reminders'),
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentSound: true,
    ),
  );

  Future<bool> _ensureInitialized() async {
    if (_initialized) return true;
    if (_unavailable) return false;
    try {
      tz_data.initializeTimeZones();
      try {
        final local = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(local.identifier));
      } catch (_) {
        // Keep the timezone package default. TZDateTime.from()
        // preserves the instant, so 09:00 local still fires at
        // 09:00 local even if the named zone could not be read.
      }
      await _plugin.initialize(
        onDidReceiveNotificationResponse: (response) {
          if (response.payload == null) return;
          // Phase 15 notification actions: "Mark paid" /
          // "Kal yaad dilao" on khata reminders, handled by the
          // app shell like a tap with an action prefix.
          final action = response.actionId;
          notificationTapPayload.value = action == null
              ? response.payload
              : 'action:$action:${response.payload}';
        },
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestSoundPermission: false,
            requestBadgePermission: false,
          ),
        ),
      );
      // Cold start from a notification tap.
      try {
        final launch = await _plugin.getNotificationAppLaunchDetails();
        final payload = launch?.notificationResponse?.payload;
        if (launch?.didNotificationLaunchApp == true && payload != null) {
          notificationTapPayload.value = payload;
        }
      } catch (_) {}
      _initialized = true;
      return true;
    } catch (e) {
      // Missing plugin (tests/desktop), OS error, etc. Notifications
      // are an enhancement; the app must run without them.
      _unavailable = true;
      if (kDebugMode) debugPrint('[notifications] unavailable: $e');
      return false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!await _ensureInitialized()) return false;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios != null) {
        return await ios.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      return false;
    } catch (e) {
      if (kDebugMode) debugPrint('[notifications] permission failed: $e');
      return false;
    }
  }

  @override
  Future<void> applyPlan(ReminderPlan plan) async {
    if (!await _ensureInitialized()) return;
    try {
      await _plugin.cancelAllPendingNotifications();
      for (final item in plan.scheduled) {
        await _plugin.zonedSchedule(
          id: item.id,
          title: item.title,
          body: item.body,
          scheduledDate: tz.TZDateTime.from(item.scheduledAt!, tz.local),
          notificationDetails: _detailsFor(item),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: item.payload,
        );
      }
      final shown = _shownIds();
      var shownChanged = false;
      for (final item in plan.immediate) {
        if (shown.contains(item.id)) continue;
        await _plugin.show(
          id: item.id,
          title: item.title,
          body: item.body,
          notificationDetails: _detailsFor(item),
          payload: item.payload,
        );
        shown.add(item.id);
        shownChanged = true;
      }
      if (shownChanged) _saveShownIds(shown);
    } catch (e) {
      if (kDebugMode) debugPrint('[notifications] applyPlan failed: $e');
    }
  }

  Set<int> _shownIds() {
    final stored = _prefs?.getStringList(_shownIdsKey) ?? const <String>[];
    return {
      ..._shownThisSession,
      for (final value in stored) ?int.tryParse(value),
    };
  }

  void _saveShownIds(Set<int> ids) {
    _shownThisSession
      ..clear()
      ..addAll(ids);
    final capped = ids.toList();
    if (capped.length > _maxShownIds) {
      capped.removeRange(0, capped.length - _maxShownIds);
    }
    _prefs?.setStringList(
      _shownIdsKey,
      capped.map((id) => id.toString()).toList(),
    );
  }
}

/// In-memory fake for tests: records the last applied plan, shows
/// each immediate id once (same contract as the real service), and
/// counts permission requests.
class FakeNotificationService implements NotificationService {
  FakeNotificationService({this.permissionGranted = true});

  bool permissionGranted;
  int permissionRequests = 0;
  int applyCount = 0;
  List<PlannedNotification> scheduled = [];
  final List<PlannedNotification> shownImmediate = [];
  final Set<int> _shownIds = {};

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permissionGranted;
  }

  @override
  Future<void> applyPlan(ReminderPlan plan) async {
    applyCount++;
    scheduled = List.of(plan.scheduled);
    for (final item in plan.immediate) {
      if (_shownIds.add(item.id)) shownImmediate.add(item);
    }
  }
}

/// Overridden in tests with [FakeNotificationService]. The real
/// service is created lazily and initializes the plugin on first
/// use, so merely watching this provider costs nothing.
final notificationServiceProvider = Provider<NotificationService>(
  (ref) =>
      LocalNotificationService(prefs: ref.watch(sharedPreferencesProvider)),
);
