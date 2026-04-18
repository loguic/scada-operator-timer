// ============================================================
// PRESENTATION LAYER — StateNotifier SCADA
// Descripción: Lógica de negocio del temporizador SCADA.
//              Calcula segundos al próximo cuarto, dispara
//              alertas y mantiene el historial actualizado.
// ============================================================

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/alerta_registro.dart';
import '../../data/repositories/alerta_repository_impl.dart';
import '../../data/services/notificacion_service.dart';
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';

// --------------- Providers ---------------

@pragma('vm:entry-point')
void callbackAlarmaPrueba() {
  NotificacionService.instancia.dispararAlertaCuarto('PRUEBA');
}

/// Provider del repositorio de alertas.
final alertaRepositoryProvider = Provider<AlertaRepositoryImpl>((ref) {
  throw UnimplementedError('Inicializar con SharedPreferences');
});

/// Provider principal del estado SCADA.
final scadaProvider =
    StateNotifierProvider<ScadaNotifier, EstadoServicio>((ref) {
  final repo = ref.watch(alertaRepositoryProvider);
  return ScadaNotifier(repo);
});

// --------------- StateNotifier ---------------

/// Controlador principal del monitor SCADA.
/// Maneja el ciclo de vida del servicio, el temporizador
/// en tiempo real y el disparo de alertas precisas.
class ScadaNotifier extends StateNotifier<EstadoServicio> {
  final AlertaRepositoryImpl _repository;
  Timer? _timer;
  bool _alertaDisparadaEsteCuarto = false;

  ScadaNotifier(this._repository) : super(EstadoServicio.inicial()) {
    _cargarHistorial();
  }

  /// Carga el historial guardado al iniciar.
  Future<void> _cargarHistorial() async {
    final historial = await _repository.obtenerHistorial(limite: 8);
    state = state.copyWith(historial: historial);
  }

  /// Inicia el servicio de monitoreo SCADA.
  Future<void> iniciarServicio() async {
    if (state.activo) return;

    await NotificacionService.instancia.mostrarNotificacionPersistente();

    //Prueba de alarma de 15 seg
    await AndroidAlarmManager.oneShot(
      const Duration(seconds: 15),
      1001,
      callbackAlarmaPrueba,
      exact: true,
      wakeup: true,
    );

    _timer = Timer.periodic(const Duration(seconds: 1), _tick);
    state = state.copyWith(activo: true);
  }

  /// Detiene el servicio de monitoreo.
  Future<void> detenerServicio() async {
    _timer?.cancel();
    _timer = null;
    await NotificacionService.instancia.cancelarTodas();
    state = state.copyWith(activo: false);
  }

  /// Tick del temporizador — se ejecuta cada segundo.
  Future<void> _tick(Timer _) async {
    final ahora = DateTime.now();
    final segundosRestantes = _calcularSegundosAlProximo(ahora);
    final progreso = _calcularProgreso(ahora);

    state = state.copyWith(
      horaActual: ahora,
      segundosRestantes: segundosRestantes,
      progresoActual: progreso,
    );

    // Disparar alerta exactamente a 30 segundos del cuarto
    if (segundosRestantes == 30 && !_alertaDisparadaEsteCuarto) {
      _alertaDisparadaEsteCuarto = true;
      await _dispararAlerta(ahora);
    }

    // Reset del flag cuando pasamos el cuarto
    if (segundosRestantes > 30) {
      _alertaDisparadaEsteCuarto = false;
    }
  }

  /// Dispara la alerta y registra en el historial.
  Future<void> _dispararAlerta(DateTime ahora) async {
    // Calcular hora exacta del próximo cuarto
    final proximoCuarto = _calcularProximoCuarto(ahora);
    final horaStr =
        '${proximoCuarto.hour.toString().padLeft(2, '0')}:${proximoCuarto.minute.toString().padLeft(2, '0')}';

    // Notificación
    await NotificacionService.instancia.dispararAlertaCuarto(horaStr);

    // Registrar en historial
    final alerta = AlertaRegistro(
      timestamp: ahora,
      numeroCuarto: _numeroCuartoActual(ahora),
    );
    await _repository.guardarAlerta(alerta);

    // Actualizar estado con nuevo historial
    final historial = await _repository.obtenerHistorial(limite: 8);
    state = state.copyWith(historial: historial);
  }

  /// Calcula los segundos que faltan para el próximo cuarto de hora.
  /// Cuartos: XX:00, XX:15, XX:30, XX:45
  int _calcularSegundosAlProximo(DateTime ahora) {
    final minutos = ahora.minute;
    final segundos = ahora.second;

    // Minutos transcurridos desde el último cuarto
    final minutosDesdeCuarto = minutos % 15;
    // Segundos totales transcurridos desde el último cuarto
    final segundosTotales = (minutosDesdeCuarto * 60) + segundos;
    // Segundos de un cuarto completo
    const segundosCuarto = 15 * 60; // 900 segundos

    return segundosCuarto - segundosTotales;
  }

  /// Calcula el progreso del cuarto actual (0.0 a 1.0).
  double _calcularProgreso(DateTime ahora) {
    final minutos = ahora.minute;
    final segundos = ahora.second;
    final segundosTotales = ((minutos % 15) * 60) + segundos;
    return segundosTotales / 900.0; // 900 = 15 min * 60 seg
  }

  /// Retorna el DateTime del próximo cuarto de hora.
  DateTime _calcularProximoCuarto(DateTime ahora) {
    final minutosRestantes = 15 - (ahora.minute % 15);
    return ahora.add(Duration(
      minutes: minutosRestantes,
      seconds: -ahora.second,
    ));
  }

  /// Número de cuarto del día (0 a 95).
  int _numeroCuartoActual(DateTime ahora) {
    return (ahora.hour * 4) + (ahora.minute ~/ 15);
  }

  /// Confirma manualmente un registro del historial.
  Future<void> confirmarRegistro(int index) async {
    final historial = List<AlertaRegistro>.from(state.historial);
    if (index < historial.length) {
      historial[index] = historial[index].confirmar();
      state = state.copyWith(historial: historial);
    }
  }

  /// Limpia el historial completo.
  Future<void> limpiarHistorial() async {
    await _repository.limpiarHistorial();
    state = state.copyWith(historial: []);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

// --------------- Factory de providers ---------------

/// Crea los providers con dependencias reales.
/// Llamar en main() antes de runApp().
Future<List<Override>> crearOverrides() async {
  final prefs = await SharedPreferences.getInstance();
  final repo = AlertaRepositoryImpl(prefs);

  return [
    alertaRepositoryProvider.overrideWithValue(repo),
  ];
}
