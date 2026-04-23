// ============================================================
// CAPA DE DOMINIO — Entidades y contratos del negocio
// Autor: SCADA Operator Timer
// Descripción: Define las reglas de negocio puras, sin
//              dependencia de Flutter o librerías externas.
// ============================================================

/// Representa un registro de alerta generado por el sistema SCADA.
class AlertaRegistro {
  /// Timestamp exacto en que se disparó la alerta.
  final DateTime timestamp;

  /// Número de cuarto de hora en el día (0–95).
  final int numeroCuarto;

  /// Indica si el operador confirmó el registro.
  final bool confirmado;

  const AlertaRegistro({
    required this.timestamp,
    required this.numeroCuarto,
    this.confirmado = false,
  });

  /// Retorna el cuarto de hora en formato legible: "HH:MM"
  String get horaFormateada {
    final h = timestamp.hour.toString().padLeft(2, '0');
    final m = timestamp.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Crea una copia con confirmación activa.
  AlertaRegistro confirmar() => AlertaRegistro(
        timestamp: timestamp,
        numeroCuarto: numeroCuarto,
        confirmado: true,
      );

  @override
  String toString() =>
      'AlertaRegistro(hora: $horaFormateada, cuarto: $numeroCuarto, confirmado: $confirmado)';
}

/// Estado global del servicio de monitoreo SCADA.
class EstadoServicio {
  /// Si el servicio de alertas está activo.
  final bool activo;

  /// Segundos restantes para el próximo cuarto de hora.
  final int segundosRestantes;

  /// Hora actual del sistema.
  final DateTime horaActual;

  /// Porcentaje transcurrido del cuarto actual (0.0 – 1.0).
  final double progresoActual;

  /// Lista de los últimos registros (máximo 8).
  final List<AlertaRegistro> historial;

  const EstadoServicio({
    required this.activo,
    required this.segundosRestantes,
    required this.horaActual,
    required this.progresoActual,
    required this.historial,
  });

  /// Estado inicial del servicio.
  factory EstadoServicio.inicial() => EstadoServicio(
        activo: false,
        segundosRestantes: 0,
        horaActual: DateTime.now(),
        progresoActual: 0.0,
        historial: [],
      );

  /// Retorna true si estamos en zona de alerta (≤10 segundos).
  bool get enZonaAlerta => segundosRestantes <= 10 && activo;

  /// Retorna true si es momento exacto de alerta.
  bool get esAlertar => segundosRestantes == 10 && activo;

  EstadoServicio copyWith({
    bool? activo,
    int? segundosRestantes,
    DateTime? horaActual,
    double? progresoActual,
    List<AlertaRegistro>? historial,
  }) {
    return EstadoServicio(
      activo: activo ?? this.activo,
      segundosRestantes: segundosRestantes ?? this.segundosRestantes,
      horaActual: horaActual ?? this.horaActual,
      progresoActual: progresoActual ?? this.progresoActual,
      historial: historial ?? this.historial,
    );
  }
}

/// Contrato del repositorio de alertas SCADA.
/// La implementación concreta vive en la capa de datos.
abstract class AlertaRepository {
  /// Guarda un registro de alerta en el almacenamiento local.
  Future<void> guardarAlerta(AlertaRegistro alerta);

  /// Recupera los últimos [limite] registros.
  Future<List<AlertaRegistro>> obtenerHistorial({int limite = 8});

  /// Elimina todo el historial.
  Future<void> limpiarHistorial();
}
