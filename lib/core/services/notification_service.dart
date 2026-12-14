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

  // Initialisation du service et du fuseau horaire.
  Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    final timezoneInfo = await FlutterTimezone.getLocalTimezone();

    tz.setLocalLocation(tz.getLocation(timezoneInfo.identifier));

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initializationSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _notifications.initialize(settings: initializationSettings);

    _initialized = true;
    debugPrint('NotificationService initialisé.');
  }

  // Demande les autorisations de notification.
  Future<void> requestPermissions() async {
    await initialize();

    final androidImplementation = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await androidImplementation?.requestNotificationsPermission();

    final iosImplementation = _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();

    await iosImplementation?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  // Génère un identifiant stable à partir de l'identifiant du rappel.
  int _notificationId(String reminderId) {
    const int offsetBasis = 2166136261;
    const int prime = 16777619;

    int hash = offsetBasis;

    for (final codeUnit in reminderId.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * prime) & 0x7fffffff;
    }

    return hash;
  }

  // Planifie une notification pour un rappel.
  Future<void> scheduleReminder(Reminder reminder) async {
    await initialize();

    // Supprime d'abord une ancienne notification.
    await cancelReminder(reminder.id);

    // Ne planifie pas si les notifications sont désactivées
    // ou si le rappel n'est pas en attente.
    if (!reminder.notificationEnabled ||
        reminder.status != ReminderStatus.pending) {
      debugPrint('Notification désactivée ou rappel non en attente.');
      return;
    }

    final notificationDate = reminder.notificationDateTime;

    if (notificationDate == null) {
      debugPrint('Aucune date de notification définie.');
      return;
    }

    final now = DateTime.now();

    // La date de notification doit être dans le futur.
    if (!notificationDate.isAfter(now)) {
      debugPrint('La date de notification est déjà passée.');
      return;
    }

    // La notification ne doit pas être postérieure à l'échéance.
    if (notificationDate.isAfter(reminder.dueDate)) {
      debugPrint('La notification dépasse la date du rappel.');
      return;
    }

    final scheduledDate = tz.TZDateTime.from(notificationDate, tz.local);

    const androidDetails = AndroidNotificationDetails(
      'vetsuivi_reminders',
      'Rappels VetSuivi',
      channelDescription: 'Notifications pour les rappels vétérinaires.',
      importance: Importance.max,
      priority: Priority.high,
      enableVibration: true,
    );

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    await _notifications.zonedSchedule(
      id: _notificationId(reminder.id),
      title: _getNotificationTitle(reminder),
      body: _getNotificationBody(reminder),
      scheduledDate: scheduledDate,
      notificationDetails: notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: reminder.id,
    );

    debugPrint(
      'Notification planifiée pour ${reminder.title} '
      'à $notificationDate',
    );

    final pendingNotifications = await _notifications
        .pendingNotificationRequests();

    final isScheduled = pendingNotifications.any(
      (notification) => notification.id == _notificationId(reminder.id),
    );

    debugPrint(
      isScheduled ? 'Notification enregistrée avec succès.' : 'La notification n apparaît pas dans la liste des notifications en attente.',
    );
  }

  // Annule la notification d'un rappel.
  Future<void> cancelReminder(String reminderId) async {
    await initialize();

    await _notifications.cancel(id: _notificationId(reminderId));

    debugPrint('Notification annulée : $reminderId');
  }

  // Annule toutes les notifications.
  Future<void> cancelAllNotifications() async {
    await initialize();

    await _notifications.cancelAll();

    debugPrint('Toutes les notifications ont été annulées.');
  }

  // Récupère les notifications en attente.
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    await initialize();

    return await _notifications.pendingNotificationRequests();
  }

  // Affiche une notification de test.
  Future<void> showTestNotification() async {
    await initialize();

    const androidDetails = AndroidNotificationDetails(
      'vetsuivi_reminders',
      'Rappels VetSuivi',
      channelDescription: 'Notifications pour les rappels vétérinaires.',
      importance: Importance.max,
      priority: Priority.high,
    );

    const darwinDetails = DarwinNotificationDetails();

    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    await _notifications.show(
      id: 999999,
      title: 'VetSuivi',
      body: 'Les notifications fonctionnent correctement.',
      notificationDetails: details,
    );
  }

  // Titre de la notification.
  String _getNotificationTitle(Reminder reminder) {
    return 'Rappel VetSuivi : ${reminder.title}';
  }

  // Contenu de la notification.
  String _getNotificationBody(Reminder reminder) {
    if (reminder.description.trim().isNotEmpty) {
      return reminder.description;
    }

    return 'Vous avez un rappel vétérinaire à consulter.';
  }
}
