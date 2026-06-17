import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../data/motivational_phrases.dart';
import '../models/habit.dart';

/// Serviço de notificações locais.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  // Faixas de IDs para evitar colisão entre tipos de notificação.
  static const int _generalReminderId = 100000;
  static const int _motivationalId = 100001;
  // Lembretes de hábito usam o próprio id do hábito (1..99999).

  Future<void> initialize() async {
    if (kIsWeb || _initialized) return;

    tz.initializeTimeZones();
    // Detecta o fuso real do dispositivo (corrige lembretes para usuários
    // fora de São Paulo / em viagem). Cai para São Paulo se falhar.
    try {
      final localName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localName));
    } catch (_) {
      try {
        tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
      } catch (_) {
        // mantém UTC se indisponível
      }
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(settings);
    _initialized = true;
  }

  Future<void> requestPermissions() async {
    if (kIsWeb) return;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();

    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    await ios?.requestPermissions(alert: true, badge: true, sound: true);
  }

  NotificationDetails get _habitDetails => const NotificationDetails(
        android: AndroidNotificationDetails(
          'habit_reminders',
          'Lembretes de hábitos',
          channelDescription: 'Lembretes no horário de cada hábito',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );

  NotificationDetails get _generalDetails => const NotificationDetails(
        android: AndroidNotificationDetails(
          'general_reminders',
          'Lembretes gerais',
          channelDescription: 'Lembrete diário e frases motivacionais',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      );

  /// Agenda o lembrete diário de um hábito (se tiver horário definido).
  Future<void> scheduleHabitReminder(Habit habit) async {
    if (kIsWeb || !habit.hasReminder || habit.id == null) return;
    final minutes = habit.reminderMinutes!;
    final hour = minutes ~/ 60;
    final minute = minutes % 60;

    await _scheduleDaily(
      id: habit.id!,
      title: 'Hora do seu hábito: ${habit.name}!',
      body: 'Não esqueça de completar "${habit.name}".',
      hour: hour,
      minute: minute,
      details: _habitDetails,
    );
  }

  Future<void> cancelHabitReminder(int habitId) async {
    if (kIsWeb) return;
    await _plugin.cancel(habitId);
  }

  /// Reagenda todos os lembretes de hábitos.
  Future<void> rescheduleAll(List<Habit> habits) async {
    if (kIsWeb) return;
    for (final h in habits) {
      if (h.id != null) await _plugin.cancel(h.id!);
      if (h.hasReminder) await scheduleHabitReminder(h);
    }
  }

  /// Agenda o lembrete geral às 21h ("Você ainda tem X hábitos hoje!").
  Future<void> scheduleGeneralReminder({int hour = 21, int minute = 0}) async {
    if (kIsWeb) return;
    await _scheduleDaily(
      id: _generalReminderId,
      title: 'RotinaCerta',
      body: 'Você ainda tem hábitos para completar hoje!',
      hour: hour,
      minute: minute,
      details: _generalDetails,
    );
  }

  Future<void> cancelGeneralReminder() async {
    if (kIsWeb) return;
    await _plugin.cancel(_generalReminderId);
  }

  /// Agenda a frase motivacional aleatória das 8h.
  Future<void> scheduleMotivational({int hour = 8, int minute = 0}) async {
    if (kIsWeb) return;
    final phrase = MotivationalPhrases
        .phrases[Random().nextInt(MotivationalPhrases.phrases.length)];
    await _scheduleDaily(
      id: _motivationalId,
      title: 'Bom dia!',
      body: phrase,
      hour: hour,
      minute: minute,
      details: _generalDetails,
    );
  }

  /// Agenda uma notificação diária recorrente.
  ///
  /// Tenta alarme exato (melhor pontualidade). Se o dispositivo não permitir
  /// alarmes exatos (ex.: Android 14+ sem a permissão concedida), cai
  /// automaticamente para alarme inexato — o lembrete ainda dispara, com
  /// pequena variação de horário, em vez de falhar.
  Future<void> _scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    required NotificationDetails details,
  }) async {
    Future<void> schedule(AndroidScheduleMode mode) {
      return _plugin.zonedSchedule(
        id,
        title,
        body,
        _nextInstanceOf(hour, minute),
        details,
        androidScheduleMode: mode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }

    try {
      await schedule(AndroidScheduleMode.exactAllowWhileIdle);
    } on PlatformException catch (e) {
      debugPrint('Alarme exato indisponível ($e). Usando inexato.');
      await schedule(AndroidScheduleMode.inexactAllowWhileIdle);
    }
  }

  Future<void> cancelMotivational() =>
      kIsWeb ? Future.value() : _plugin.cancel(_motivationalId);

  Future<void> cancelAll() =>
      kIsWeb ? Future.value() : _plugin.cancelAll();

  tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
