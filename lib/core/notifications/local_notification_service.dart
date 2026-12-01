import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'notification_service.dart';

class LocalNotificationService implements AppNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService _instance =
      LocalNotificationService._();

  factory LocalNotificationService() => _instance;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// Tracks whether notification plugin initialized successfully.
  /// Used as a guard to prevent runtime crashes on unsupported or failed environments.
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'accounting_app_channel',
    'اعلان‌های برنامه',
    description: 'اعلان‌های عمومی و یادآوری اشتراک.',
    importance: Importance.max,
  );

  @override
  Future<void> initialize() async {
    try {
      tzdata.initializeTimeZones();

      // Platform-specific initialization settings for Android, iOS, macOS, Linux, and Windows.
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = DarwinInitializationSettings();
      const macOS = DarwinInitializationSettings();
      const linux = LinuxInitializationSettings(
        defaultActionName: 'Open notification',
      );

      // Windows Toast Notification configuration:
      // - appName: Displayed title in Windows Action Center / Toast header.
      // - appUserModelId: Unique AUMID identifier (reverse-domain) for Windows app notification grouping.
      // - guid: COM GUID string for Windows notification toast registration.
      const windows = WindowsInitializationSettings(
        appName: 'دخل‌چی',
        appUserModelId: 'ir.dakhlchi.accounting_app',
        guid: 'f2b84234-7299-4444-8888-123456789abc',
      );

      const settings = InitializationSettings(
        android: android,
        iOS: ios,
        macOS: macOS,
        linux: linux,
        windows: windows,
      );

      final initialized = await _plugin.initialize(settings: settings);
      _isInitialized = initialized ?? true;

      final androidImplementation = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidImplementation?.createNotificationChannel(_channel);
      await androidImplementation?.requestNotificationsPermission();
      await androidImplementation?.requestExactAlarmsPermission();

      final iosImplementation = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      await iosImplementation?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );

      final macOSImplementation = _plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >();
      await macOSImplementation?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (error, stackTrace) {
      _isInitialized = false;
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'accounting_app.notifications',
          context: ErrorSummary('Local notification initialization failed.'),
        ),
      );
    }
  }

  @override
  Future<void> show({
    required String title,
    required String body,
    String? payload,
    int? id,
  }) async {
    // Guard against uninitialized calls on unsupported/failed environments
    if (!_isInitialized) return;

    // Notification ID must fit within a 32-bit signed integer [-2^31, 2^31 - 1].
    // Mask millisecondsSinceEpoch to 31 bits (0 to 2,147,483,647) when id is omitted.
    final notificationId =
        id ?? (DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF);
    await _plugin.show(
      id: notificationId,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'accounting_app_channel',
          'اعلان‌های برنامه',
          channelDescription: 'اعلان‌های عمومی و یادآوری اشتراک.',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
      ),
      payload: payload,
    );
  }

  @override
  Future<void> schedule({
    required int id,
    required DateTime scheduledAt,
    required String title,
    required String body,
    String? payload,
  }) async {
    // Guard against uninitialized calls on unsupported/failed environments
    if (!_isInitialized) return;
    final scheduledDate = tz.TZDateTime.from(scheduledAt.toLocal(), tz.local);

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'accounting_app_channel',
            'اعلان‌های برنامه',
            channelDescription: 'اعلان‌های عمومی و یادآوری اشتراک.',
            importance: Importance.max,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
          macOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
      );
    } on PlatformException catch (e) {
      if (e.code == 'exact_alarms_not_permitted') {
        // Fallback to inexact scheduling if exact alarm permission is restricted on Android 12+
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: scheduledDate,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'accounting_app_channel',
              'اعلان‌های برنامه',
              channelDescription: 'اعلان‌های عمومی و یادآوری اشتراک.',
              importance: Importance.max,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(),
            macOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: payload,
        );
      } else {
        rethrow;
      }
    }
  }

  @override
  Future<void> cancel(int id) async {
    // Guard against uninitialized calls on unsupported/failed environments
    if (!_isInitialized) return;
    await _plugin.cancel(id: id);
  }

  @override
  Future<void> cancelAll() async {
    // Guard against uninitialized calls on unsupported/failed environments
    if (!_isInitialized) return;
    await _plugin.cancelAll();
  }
}
