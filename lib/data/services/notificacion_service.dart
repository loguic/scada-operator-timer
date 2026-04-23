// ============================================================
// SERVICIO DE NOTIFICACIONES — Alertas exactas SCADA
// Descripción: Gestiona notificaciones locales con precisión
//              de segundos, vibración y sonido. Funciona con
//              pantalla apagada y app en segundo plano.
// ============================================================

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'dart:typed_data';

/// Servicio singleton para gestionar todas las notificaciones SCADA.
class NotificacionService {
  NotificacionService._();
  static final NotificacionService instancia = NotificacionService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _idNotificacionPersistente = 1;
  static const int _idAlertaCuarto = 2;
  static const String _canalAlertas = 'scada_alertas';
  static const String _canalPersistente = 'scada_servicio';

  /// Inicializa el plugin y crea los canales de notificación.
  Future<void> inicializar() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificacionTocada,
    );

    await _crearCanales();
  }

  /// Crea los canales de notificación de Android (requerido API 26+).
  Future<void> _crearCanales() async {
    final canalAlerta = AndroidNotificationChannel(
      _canalAlertas,
      'Alertas SCADA',
      description: 'Alertas de cuarto de hora para operador SCADA',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 500, 200, 500, 200, 500]),
      enableLights: true,
      ledColor: Color(0xFFFFAA00),
    );

    const canalServicio = AndroidNotificationChannel(
      _canalPersistente,
      'Servicio SCADA Activo',
      description: 'Indica que el monitor SCADA está corriendo',
      importance: Importance.low,
      playSound: false,
    );

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(canalAlerta);
    await androidPlugin?.createNotificationChannel(canalServicio);
  }

  /// Muestra la notificación persistente en la barra de estado.
  Future<void> mostrarNotificacionPersistente() async {
    const androidDetails = AndroidNotificationDetails(
      _canalPersistente,
      'Servicio SCADA Activo',
      channelDescription: 'Monitor SCADA corriendo en segundo plano',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      icon: '@mipmap/ic_launcher',
      color: Color(0xFF00FF88),
    );

    const details = NotificationDetails(android: androidDetails);

    await _plugin.show(
      _idNotificacionPersistente,
      '⚙️ SCADA Monitor ACTIVO',
      'Alertas cada 15 min — Próximo cuarto en curso',
      details,
    );
  }

  /// Dispara la alerta de cuarto de hora con vibración y sonido.
  Future<void> dispararAlertaCuarto(String horaProxima) async {
    final androidDetails = AndroidNotificationDetails(
      _canalAlertas,
      'Alertas SCADA',
      channelDescription: 'Alerta de cuarto de hora',
      importance: Importance.max,
      priority: Priority.max,
      fullScreenIntent: true,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
      vibrationPattern: Int64List.fromList([0, 800, 200, 800, 200, 800]),
      enableLights: true,
      ledColor: const Color(0xFFFFAA00),
      ledOnMs: 300,
      ledOffMs: 100,
      color: const Color(0xFFFFAA00),
      icon: '@mipmap/ic_launcher',
      ticker: '⚠️ SCADA: Registra en 10 segundos',
    );

    final details = NotificationDetails(android: androidDetails);

    await _plugin.show(
      _idAlertaCuarto,
      '⚠️ REGISTRA AHORA',
      '📋 Cuarto de hora $horaProxima — Tienes 10 segundos',
      details,
    );
  }

  /// Cancela la notificación persistente.
  Future<void> cancelarPersistente() async {
    await _plugin.cancel(_idNotificacionPersistente);
  }

  /// Cancela todas las notificaciones activas.
  Future<void> cancelarTodas() async {
    await _plugin.cancelAll();
  }

  void _onNotificacionTocada(NotificationResponse response) {
    // Aquí se puede navegar a una pantalla específica si se desea
    debugPrint('Notificación tocada: ${response.id}');
  }
}

// Extensión para crear Int64List fácilmente
extension on List<int> {
  Int64List toInt64List() => Int64List.fromList(this);
}
