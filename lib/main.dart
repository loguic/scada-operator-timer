// ============================================================
// PUNTO DE ENTRADA — main.dart
// Descripción: Inicializa Flutter, solicita permisos Android,
//              configura Riverpod y lanza la aplicación SCADA.
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'data/services/notificacion_service.dart';
import 'presentation/providers/scada_provider.dart';
import 'presentation/screens/pantalla_scada.dart';
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';

/// Punto de entrada principal de la aplicación.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializar localización en español
  await initializeDateFormatting('es', null);

  // Bloquear orientación en vertical
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  // Estilo de la barra de estado (oscuro)
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0A0E1A),
    ),
  );

  // Inicializar servicio de notificaciones
  await NotificacionService.instancia.inicializar();

  // Inicializa el motor de alarmas de Android para ejecutar tareas programadas
  // incluso cuando la app está en segundo plano o la pantalla está bloqueada.
  await AndroidAlarmManager.initialize();

  // Solicitar permisos necesarios
  await _solicitarPermisos();

  // Crear overrides de Riverpod con dependencias reales
  final overrides = await crearOverrides();

  runApp(
    ProviderScope(
      overrides: overrides,
      child: const ScadaApp(),
    ),
  );
}

/// Solicita todos los permisos requeridos en Android 12+.
Future<void> _solicitarPermisos() async {
  // Permiso de notificaciones (Android 13+)
  await Permission.notification.request();

  // Permiso de alarmas exactas (Android 12+)
  await Permission.scheduleExactAlarm.request();

  // Ignorar optimización de batería para alertas en segundo plano
  final batteryStatus = await Permission.ignoreBatteryOptimizations.status;
  if (!batteryStatus.isGranted) {
    await Permission.ignoreBatteryOptimizations.request();
  }
}

/// Widget raíz de la aplicación.
class ScadaApp extends StatelessWidget {
  const ScadaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SCADA Operator Timer',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      home: const PantallaScada(),
    );
  }

  /// Tema oscuro industrial para la aplicación.
  ThemeData _buildTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0A0E1A),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF00FF88),
        secondary: Color(0xFFFFAA00),
        error: Color(0xFFFF3B3B),
        surface: Color(0xFF111827),
      ),
      textTheme: GoogleFonts.shareTechTextTheme(
        ThemeData.dark().textTheme,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF111827),
        foregroundColor: Color(0xFFE8F0FF),
      ),
    );
  }
}
