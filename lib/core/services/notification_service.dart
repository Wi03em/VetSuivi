import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../features/reminders/models/reminder.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const String _channelId = 'vetsuivi_reminders';
  static const String _channelName = 'Rappels VetSuivi';
  static const String _channelDescription =
      'Notifications pour les vaccinations, traitements et rendez-vous.';

  // --------------------------------------------------
  // INITIALISATION
  // --------------------------------------------------

  Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    final timezoneInfo = await FlutterTimezone.getLocalTimezone();

    tz.setLocalLocation(tz.getLocation(timezoneInfo.identifier));

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const initializationSettings = InitializationSettings(
      android: androidSettings,
      iOS: DarwinInitializationSettings(),
    );

    await _notifications.initialize(settings: initializationSettings);

    _initialized = true;

    debugPrint('VetSuivi : NotificationService initialisé.');

    debugPrint('Fuseau horaire : ${timezoneInfo.identifier}');
  }

  // --------------------------------------------------
  // AUTORISATIONS
  // --------------------------------------------------

  Future<bool> requestPermissions() async {
    await initialize();

    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidImplementation = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      final granted = await androidImplementation
          ?.requestNotificationsPermission();

      final result = granted ?? false;

      debugPrint('Permission Android notifications : $result');

      return result;
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final iosImplementation = _notifications
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();

      final granted = await iosImplementation?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );

      final result = granted ?? false;

      debugPrint('Permission iOS notifications : $result');

      return result;
    }

    return true;
  }

  // --------------------------------------------------
  // IDENTIFIANT UNIQUE
  // --------------------------------------------------

  int _notificationId(String reminderId) {
    var hash = 0x811C9DC5;

    for (final codeUnit in reminderId.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 0x01000193) & 0x7FFFFFFF;
    }

    return hash;
  }

  // --------------------------------------------------
  // PROGRAMMER UNE NOTIFICATION
  // --------------------------------------------------

  Future<void> scheduleReminder(Reminder reminder) async {
    await initialize();

    // Annuler une ancienne notification du même rappel.
    await cancelReminder(reminder.id);

    // Ne pas programmer les rappels désactivés,
    // terminés ou annulés.
    if (!reminder.notificationEnabled ||
        reminder.status != ReminderStatus.pending) {
      debugPrint('Notification ignorée : rappel désactivé ou non en attente.');
      return;
    }

    final notificationDate = reminder.notificationDateTime;

    if (notificationDate == null) {
      throw ArgumentError('Aucune date de notification définie.');
    }

    if (!notificationDate.isAfter(DateTime.now())) {
      throw ArgumentError('La date de notification doit être dans le futur.');
    }

    final notificationDay = DateTime(
      notificationDate.year,
      notificationDate.month,
      notificationDate.day,
    );

    final dueDay = DateTime(
      reminder.dueDate.year,
      reminder.dueDate.month,
      reminder.dueDate.day,
    );

    if (notificationDay.isAfter(dueDay)) {
      throw ArgumentError(
        'La notification doit être programmée au plus tard '
        'le jour du rappel.',
      );
    }

    final scheduledDate = tz.TZDateTime.from(notificationDate, tz.local);

    const notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    final id = _notificationId(reminder.id);

    debugPrint('Programmation notification :');
    debugPrint('ID : $id');
    debugPrint('Titre : ${reminder.title}');
    debugPrint('Date : $scheduledDate');

    await _notifications.zonedSchedule(
      id: id,
      title: _getNotificationTitle(reminder),
      body: _getNotificationBody(reminder),
      scheduledDate: scheduledDate,
      notificationDetails: notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: reminder.id,
    );

    // Vérifier que la notification est bien enregistrée.
    final pending = await getPendingNotifications();

    final exists = pending.any((notification) => notification.id == id);

    debugPrint(
      exists
          ? 'Notification programmée avec succès.'
          : 'Attention : notification absente des notifications en attente.',
    );

    if (!exists) {
      throw Exception('La notification n’a pas été enregistrée.');
    }
  }

  // --------------------------------------------------
  // ANNULER UNE NOTIFICATION
  // --------------------------------------------------

  Future<void> cancelReminder(String reminderId) async {
    await initialize();

    await _notifications.cancel(id: _notificationId(reminderId));

    debugPrint('Notification annulée pour le rappel $reminderId');
  }

  // --------------------------------------------------
  // ANNULER TOUTES LES NOTIFICATIONS
  // --------------------------------------------------

  Future<void> cancelAllNotifications() async {
    await initialize();

    await _notifications.cancelAll();

    debugPrint('Toutes les notifications ont été annulées.');
  }

  // --------------------------------------------------
  // CONSULTER LES NOTIFICATIONS EN ATTENTE
  // --------------------------------------------------

  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    await initialize();

    return await _notifications.pendingNotificationRequests();
  }

  // --------------------------------------------------
  // TEST IMMÉDIAT
  // --------------------------------------------------

  Future<void> showTestNotification() async {
    await initialize();

    const notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await _notifications.show(
      id: 999999,
      title: 'VetSuivi',
      body: 'Test de notification réussi !',
      notificationDetails: notificationDetails,
    );

    debugPrint('Notification de test envoyée.');
  }

  // --------------------------------------------------
  // TITRE DE LA NOTIFICATION
  // --------------------------------------------------

  String _getNotificationTitle(Reminder reminder) {
    switch (reminder.type) {
      case ReminderType.vaccination:
        return 'Rappel de vaccination';

      case ReminderType.treatment:
        return 'Rappel de traitement';

      case ReminderType.appointment:
        return 'Rappel de rendez-vous';
    }
  }

  // --------------------------------------------------
  // CONTENU DE LA NOTIFICATION
  // --------------------------------------------------

  String _getNotificationBody(Reminder reminder) {
    if (reminder.description.trim().isNotEmpty) {
      return '${reminder.title} : ${reminder.description}';
    }

    return reminder.title;
  }
}
