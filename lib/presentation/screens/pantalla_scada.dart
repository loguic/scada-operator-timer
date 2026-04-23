// ============================================================
// PANTALLA PRINCIPAL — UI Industrial HMI / SCADA
// Descripción: Interfaz tipo panel de control industrial con
//              tema oscuro, colores HMI y animaciones de alerta.
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/alerta_registro.dart';
import '../providers/scada_provider.dart';

/// Colores del sistema HMI industrial.
class HmiColors {
  static const fondo = Color(0xFF0A0E1A);
  static const fondoPanel = Color(0xFF111827);
  static const fondoTarjeta = Color(0xFF1A2235);
  static const borde = Color(0xFF2A3A5C);
  static const verde = Color(0xFF00FF88);
  static const verdeOscuro = Color(0xFF004D29);
  static const amarillo = Color(0xFFFFAA00);
  static const amarilloOscuro = Color(0xFF3D2A00);
  static const rojo = Color(0xFFFF3B3B);
  static const rojoOscuro = Color(0xFF3D0000);
  static const azul = Color(0xFF00AAFF);
  static const grisTexto = Color(0xFF8899BB);
  static const blanco = Color(0xFFE8F0FF);
}

class PantallaScada extends ConsumerStatefulWidget {
  const PantallaScada({super.key});

  @override
  ConsumerState<PantallaScada> createState() => _PantallaScadaState();
}

class _PantallaScadaState extends ConsumerState<PantallaScada>
    with TickerProviderStateMixin {
  late AnimationController _pulsoController;
  late Animation<double> _pulsoAnim;

  @override
  void initState() {
    super.initState();
    _pulsoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _pulsoAnim = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _pulsoController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulsoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(scadaProvider);

    return Scaffold(
      backgroundColor: HmiColors.fondo,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(estado),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildRelojPrincipal(estado),
                    const SizedBox(height: 16),
                    _buildCuentaRegresiva(estado),
                    const SizedBox(height: 16),
                    _buildBarraProgreso(estado),
                    const SizedBox(height: 16),
                    _buildControles(estado),
                    const SizedBox(height: 16),
                    _buildHistorial(estado),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- Header ----
  Widget _buildHeader(EstadoServicio estado) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: HmiColors.fondoPanel,
        border: Border(
          bottom: BorderSide(color: HmiColors.borde, width: 1),
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'SCADA TIMER',
                style: GoogleFonts.shareTech(
                  fontSize: 20,
                  color: HmiColors.blanco,
                  letterSpacing: 2,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 12),
              AnimatedBuilder(
                animation: _pulsoAnim,
                builder: (_, __) => Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: estado.activo
                        ? HmiColors.verde.withOpacity(_pulsoAnim.value)
                        : HmiColors.grisTexto,
                    boxShadow: estado.activo
                        ? [
                            BoxShadow(
                              color: HmiColors.verde.withOpacity(0.5),
                              blurRadius: 8,
                              spreadRadius: 2,
                            ),
                          ]
                        : [],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                estado.activo ? 'ACTIVO' : 'INACTIVO',
                style: GoogleFonts.shareTech(
                  fontSize: 11,
                  color: estado.activo ? HmiColors.verde : HmiColors.grisTexto,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          Positioned(
            right: 0,
            child: IconButton(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Ajustes'),
                    content: const Text('Pantalla de ajustes en construcción'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cerrar'),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(
                Icons.settings_outlined,
                color: HmiColors.grisTexto,
                size: 20,
              ),
              tooltip: 'Ajustes',
            ),
          ),
        ],
      ),
    );
  }

  // ---- Reloj principal ----
  Widget _buildRelojPrincipal(EstadoServicio estado) {
    final hora = DateFormat('HH:mm:ss').format(estado.horaActual);
    final fecha = DateFormat('EEEE d MMM yyyy', 'es').format(estado.horaActual);

    return _Panel(
      child: Column(
        children: [
          Text(
            'HORA DEL SISTEMA',
            style: GoogleFonts.shareTech(
              fontSize: 11,
              color: HmiColors.grisTexto,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hora,
            style: GoogleFonts.shareTech(
              fontSize: 56,
              color: HmiColors.blanco,
              letterSpacing: 6,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            fecha.toUpperCase(),
            style: GoogleFonts.shareTech(
              fontSize: 12,
              color: HmiColors.grisTexto,
              letterSpacing: 2,
            ),
          ),
        ],
      ),
    );
  }

  // ---- Cuenta regresiva ----
  Widget _buildCuentaRegresiva(EstadoServicio estado) {
    final segundos = estado.segundosRestantes;
    final minutos = segundos ~/ 60;
    final segs = segundos % 60;
    final enAlerta = estado.enZonaAlerta;

    final colorPrincipal = enAlerta
        ? (segundos <= 10 ? HmiColors.rojo : HmiColors.amarillo)
        : HmiColors.azul;

    final proximoCuarto = _proximoCuartoStr(estado.horaActual);

    return _Panel(
      colorBorde: colorPrincipal,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PRÓXIMO CUARTO',
                style: GoogleFonts.shareTech(
                  fontSize: 11,
                  color: HmiColors.grisTexto,
                  letterSpacing: 3,
                ),
              ),
              Text(
                proximoCuarto,
                style: GoogleFonts.shareTech(
                  fontSize: 14,
                  color: colorPrincipal,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (enAlerta)
            AnimatedBuilder(
              animation: _pulsoAnim,
              builder: (_, __) => Opacity(
                opacity: _pulsoAnim.value,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: colorPrincipal.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: colorPrincipal, width: 1),
                  ),
                  child: Text(
                    '⚠  REGISTRA AHORA',
                    style: GoogleFonts.shareTech(
                      fontSize: 16,
                      color: colorPrincipal,
                      letterSpacing: 3,
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            estado.activo
                ? '${minutos.toString().padLeft(2, '0')}:${segs.toString().padLeft(2, '0')}'
                : '--:--',
            style: GoogleFonts.shareTech(
              fontSize: 48,
              color: colorPrincipal,
              letterSpacing: 8,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            'MINUTOS : SEGUNDOS',
            style: GoogleFonts.shareTech(
              fontSize: 10,
              color: HmiColors.grisTexto,
              letterSpacing: 3,
            ),
          ),
        ],
      ),
    );
  }

  // ---- Barra de progreso ----
  Widget _buildBarraProgreso(EstadoServicio estado) {
    final progreso = estado.activo ? estado.progresoActual : 0.0;
    final color = progreso > 0.85
        ? HmiColors.rojo
        : progreso > 0.7
            ? HmiColors.amarillo
            : HmiColors.verde;

    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PROGRESO DEL CUARTO',
                style: GoogleFonts.shareTech(
                  fontSize: 11,
                  color: HmiColors.grisTexto,
                  letterSpacing: 3,
                ),
              ),
              Text(
                '${(progreso * 100).toStringAsFixed(1)}%',
                style: GoogleFonts.shareTech(
                  fontSize: 13,
                  color: color,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LinearPercentIndicator(
            lineHeight: 14,
            percent: progreso.clamp(0.0, 1.0),
            backgroundColor: HmiColors.borde,
            progressColor: color,
            barRadius: const Radius.circular(4),
            padding: EdgeInsets.zero,
            animation: false,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('00:00',
                  style: GoogleFonts.shareTech(
                      fontSize: 10, color: HmiColors.grisTexto)),
              Text('07:30',
                  style: GoogleFonts.shareTech(
                      fontSize: 10, color: HmiColors.grisTexto)),
              Text('15:00',
                  style: GoogleFonts.shareTech(
                      fontSize: 10, color: HmiColors.grisTexto)),
            ],
          ),
        ],
      ),
    );
  }

  // ---- Controles ON/OFF ----
  Widget _buildControles(EstadoServicio estado) {
    return Row(
      children: [
        Flexible(
          flex: 4,
          child: _BotonHmi(
            texto: estado.activo ? '⏹  DETENER' : '▶  INICIAR',
            color: estado.activo ? HmiColors.rojo : HmiColors.verde,
            onTap: () async {
              if (estado.activo) {
                await ref.read(scadaProvider.notifier).detenerServicio();
              } else {
                await ref.read(scadaProvider.notifier).iniciarServicio();
              }
            },
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          flex: 5,
          child: _BotonHmi(
            texto: 'LIMPIAR LOG',
            color: HmiColors.grisTexto,
            onTap: () async {
              await ref.read(scadaProvider.notifier).limpiarHistorial();
            },
          ),
        ),
      ],
    );
  }

  // ---- Historial ----
  Widget _buildHistorial(EstadoServicio estado) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'HISTORIAL DE REGISTROS',
            style: GoogleFonts.shareTech(
              fontSize: 11,
              color: HmiColors.grisTexto,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 12),
          if (estado.historial.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Sin registros aún',
                  style: GoogleFonts.shareTech(
                      fontSize: 14, color: HmiColors.grisTexto),
                ),
              ),
            )
          else
            ...estado.historial.asMap().entries.map(
                  (e) => _FilaHistorial(
                    alerta: e.value,
                    index: e.key,
                    onConfirmar: () => ref
                        .read(scadaProvider.notifier)
                        .confirmarRegistro(e.key),
                  ),
                ),
        ],
      ),
    );
  }

  /// Calcula la hora del próximo cuarto de hora.
  String _proximoCuartoStr(DateTime ahora) {
    final minutos = ahora.minute;
    final minutosRestantes = 15 - (minutos % 15);
    final proximo = ahora.add(Duration(minutes: minutosRestantes));
    return '${proximo.hour.toString().padLeft(2, '0')}:${(proximo.minute ~/ 15 * 15).toString().padLeft(2, '0')}';
  }
}

// ============================================================
// WIDGETS AUXILIARES
// ============================================================

/// Panel contenedor estilo HMI.
class _Panel extends StatelessWidget {
  final Widget child;
  final Color? colorBorde;

  const _Panel({required this.child, this.colorBorde});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HmiColors.fondoTarjeta,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: colorBorde ?? HmiColors.borde,
          width: colorBorde != null ? 1.5 : 1,
        ),
        boxShadow: colorBorde != null
            ? [
                BoxShadow(
                  color: colorBorde!.withOpacity(0.15),
                  blurRadius: 12,
                  spreadRadius: 1,
                )
              ]
            : [],
      ),
      child: child,
    );
  }
}

/// Botón estilo panel industrial.
class _BotonHmi extends StatelessWidget {
  final String texto;
  final Color color;
  final VoidCallback onTap;

  const _BotonHmi({
    required this.texto,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color, width: 1.5),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (texto == 'LIMPIAR LOG') ...[
                Icon(
                  Icons.delete_sweep_outlined,
                  color: color,
                  size: 20,
                ),
                const SizedBox(width: 10),
              ],
              Text(
                texto,
                style: GoogleFonts.shareTech(
                  fontSize: 14,
                  color: color,
                  letterSpacing: 2,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fila de un registro en el historial.
class _FilaHistorial extends StatelessWidget {
  final AlertaRegistro alerta;
  final int index;
  final VoidCallback onConfirmar;

  const _FilaHistorial({
    required this.alerta,
    required this.index,
    required this.onConfirmar,
  });

  @override
  Widget build(BuildContext context) {
    final color = alerta.confirmado ? HmiColors.verde : HmiColors.amarillo;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            alerta.horaFormateada,
            style: GoogleFonts.shareTech(
              fontSize: 16,
              color: HmiColors.blanco,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'CUARTO #${(alerta.numeroCuarto + 1).toString().padLeft(2, '0')}',
            style: GoogleFonts.shareTech(
              fontSize: 12,
              color: HmiColors.grisTexto,
              letterSpacing: 1,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: alerta.confirmado ? null : onConfirmar,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: color.withOpacity(0.5)),
              ),
              child: Text(
                alerta.confirmado ? '✓ OK' : 'CONFIRMAR',
                style: GoogleFonts.shareTech(
                  fontSize: 11,
                  color: color,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
