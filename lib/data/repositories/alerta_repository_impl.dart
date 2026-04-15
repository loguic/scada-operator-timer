// ============================================================
// CAPA DE DATOS — Implementación del repositorio
// Descripción: Persiste las alertas SCADA usando SharedPreferences.
//              Serializa/deserializa AlertaRegistro en JSON.
// ============================================================

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/alerta_registro.dart';

/// Implementación concreta del repositorio usando almacenamiento local.
class AlertaRepositoryImpl implements AlertaRepository {
  static const String _kHistorialKey = 'scada_historial_alertas';

  final SharedPreferences _prefs;

  AlertaRepositoryImpl(this._prefs);

  @override
  Future<void> guardarAlerta(AlertaRegistro alerta) async {
    final historial = await obtenerHistorial(limite: 100);
    historial.insert(0, alerta);

    // Mantener máximo 96 registros (un día completo)
    final limitado = historial.take(96).toList();

    final jsonList = limitado.map(_alertaToJson).toList();
    await _prefs.setString(_kHistorialKey, jsonEncode(jsonList));
  }

  @override
  Future<List<AlertaRegistro>> obtenerHistorial({int limite = 8}) async {
    final jsonStr = _prefs.getString(_kHistorialKey);
    if (jsonStr == null) return [];

    try {
      final jsonList = jsonDecode(jsonStr) as List<dynamic>;
      final alertas = jsonList
          .map((e) => _alertaFromJson(e as Map<String, dynamic>))
          .toList();
      return alertas.take(limite).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> limpiarHistorial() async {
    await _prefs.remove(_kHistorialKey);
  }

  // --- Serialización privada ---

  Map<String, dynamic> _alertaToJson(AlertaRegistro a) => {
        'timestamp': a.timestamp.toIso8601String(),
        'numeroCuarto': a.numeroCuarto,
        'confirmado': a.confirmado,
      };

  AlertaRegistro _alertaFromJson(Map<String, dynamic> json) => AlertaRegistro(
        timestamp: DateTime.parse(json['timestamp'] as String),
        numeroCuarto: json['numeroCuarto'] as int,
        confirmado: json['confirmado'] as bool? ?? false,
      );
}
