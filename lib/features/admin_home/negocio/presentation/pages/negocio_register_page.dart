import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:sueltito_shared/sueltito_shared.dart';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../../../nfc/infra/nfc_service.dart';
import '../../data/negocio_api.dart';

class NegocioRegisterPage extends StatefulWidget {
  final String tagUid;
  final String idTag;

  const NegocioRegisterPage({
    super.key,
    required this.tagUid,
    required this.idTag,
  });

  @override
  State<NegocioRegisterPage> createState() => _NegocioRegisterPageState();
}

class _NegocioRegisterPageState extends State<NegocioRegisterPage> {
  late final Dio _dio;
  late final NegocioApi _api;
  final _nfc = NfcService();

  final _docCtrl = TextEditingController();
  final _compleCtrl = TextEditingController();
  final _placaCtrl = TextEditingController();

  String? _tipoServicio; // TRUFI, TAXI...
  String? _municipio;    // LA PAZ, EL ALTO

  bool _loadingBuscar = false;
  bool _loadingGuardar = false;

  String _nombre = '';
  String _celular = '';
  String _correo = '';
  String _idUsuario = '';

  @override
  void initState() {
    super.initState();
    _dio = Dio(
      BaseOptions(
        baseUrl: dotenv.env['API_BASE_URL'] ?? 'https://backend-sueltito.vercel.app',
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );
    _api = NegocioApi(_dio);
  }

  @override
  void dispose() {
    _docCtrl.dispose();
    _compleCtrl.dispose();
    _placaCtrl.dispose();
    super.dispose();
  }

  String _codigoEntidadDesdeMunicipio(String? m) {
    if (m == 'LA PAZ') return '10002';
    if (m == 'EL ALTO') return '10003';
    return '10002';
  }

  String _tipoServicioId(String? s) {
    if (s == 'TRUFI ZONAL') return '01';
    if (s == 'TRUFI') return '02';
    if (s == 'MINIBUS/CARRY') return '03';
    if (s == 'TAXI') return '04';
    return '01';
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  InputDecoration _dec(String hint, {Widget? suffix}) => InputDecoration(
        hintText: hint,
        suffixIcon: suffix,
        filled: true,
        fillColor: SueltitoColors.textWhite,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: SueltitoColors.primaryGreen.withOpacity(0.25)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: SueltitoColors.primaryGreen),
        ),
        isDense: true,
      );

  void _limpiar() {
    _docCtrl.clear();
    _compleCtrl.clear();
    _placaCtrl.clear();
    setState(() {
      _tipoServicio = null;
      _municipio = null;
      _nombre = '';
      _celular = '';
      _correo = '';
      _idUsuario = '';
    });
  }

  Future<void> _buscarConductor() async {
    if (_loadingBuscar) return;

    final doc = _docCtrl.text.trim();
    final comp = _compleCtrl.text.trim();

    if (doc.isEmpty) {
      _snack('Ingresa Documento Identidad.');
      return;
    }

    setState(() => _loadingBuscar = true);

    try {
      final data = await _api.buscarUsuarioPerfil(
        documento: doc,
        complemento: comp,
        perfil: 'CONDUCTOR',
      );

      final ok = data['continuar_flujo'] == true;
      final msg = (data['mensaje'] ?? '').toString();

      if (!ok) {
        _snack(msg.isEmpty ? 'No se encontró conductor.' : msg);
        return;
      }

      final d = data['data'];
      if (d is Map && d['usuario'] is List && (d['usuario'] as List).isNotEmpty) {
        final u = (d['usuario'] as List).first;
        if (u is Map) {
          final nombre = '${u["nombre"] ?? ""} ${u["primer_apellido"] ?? ""} ${u["segundo_apellido"] ?? ""}'.trim();

          setState(() {
            _idUsuario = (u['id'] ?? '').toString();
            _nombre = nombre;
            _celular = (u['celular'] ?? '').toString();
            _correo = (u['correo'] ?? '').toString();
          });

          HapticFeedback.mediumImpact();
          return;
        }
      }

      _snack('Usuario obtenido, pero sin datos válidos.');
    } catch (_) {
      _snack('Error al buscar. Reintenta.');
    } finally {
      if (mounted) setState(() => _loadingBuscar = false);
    }
  }

  Future<void> _guardar() async {
    if (_loadingGuardar) return;

    final placa = _placaCtrl.text.trim().toUpperCase();

    if (_idUsuario.isEmpty) {
      _snack('Primero busca al conductor por CI.');
      return;
    }
    if (_municipio == null) {
      _snack('Selecciona Municipio.');
      return;
    }
    if (_tipoServicio == null) {
      _snack('Selecciona Tipo Servicio.');
      return;
    }
    if (placa.isEmpty) {
      _snack('Ingresa Placa.');
      return;
    }

    setState(() => _loadingGuardar = true);

    try {
      // 1) Registrar negocio en backend
      final codigoEntidad = _codigoEntidadDesdeMunicipio(_municipio);
      final tipoServicio = _tipoServicioId(_tipoServicio);

      final resp = await _api.registrarNegocio(
        codigoEntidad: codigoEntidad,
        tipoServicio: tipoServicio,
        nombreServicio: _tipoServicio!,
        tipoIdentificador: 'PLACA',
        identificador: placa,
        idUsuario: _idUsuario,
        idTag: widget.idTag,
      );

      final ok = resp['continuar_flujo'] == true;
      final msg = (resp['mensaje'] ?? '').toString();

      if (!ok) {
        _snack(msg.isEmpty ? 'No se pudo registrar el negocio.' : msg);
        return;
      }

      // 2) Armar JSON NFC (compacto) y escribir ENCRIPTADO
      final payload = <String, dynamic>{
        "t": {"uid": widget.tagUid, "id": widget.idTag},
        "s": {
          "tp": "01", // fijo PASAJES
          "n": _tipoServicio,
          "e": codigoEntidad,
          "tt": tipoServicio,
          "ti": "PLACA",
          "id": placa,
        },
        "p": {"id": _idUsuario, "c": _celular, "n": _nombre},
      };

      _snack('Acerca el NFC para grabar...');

      await _nfc.pollAndWriteEncryptedJson(
        data: payload,
        enableLock: false, // ✅ primero en false. Cuando pruebes OK, lo subimos a true.
        pwdHex: '31323334', // "1234" (cámbialo después)
        packHex: 'A1B2',
      );

      _snack('Negocio y NFC grabados ✅');
      HapticFeedback.mediumImpact();
    } on DioException catch (e) {
      final r = e.response?.data;
      if (r is Map && r['mensaje'] != null) {
        _snack(r['mensaje'].toString());
      } else {
        _snack('Error al guardar. Reintenta.');
      }
    } catch (e) {
      _snack('Error al grabar NFC. Reintenta.');
    } finally {
      if (mounted) setState(() => _loadingGuardar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SueltitoColors.backgroundGreen,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: SueltitoColors.primaryGreen),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Registrar Negocio',
          style: TextStyle(
            color: SueltitoColors.primaryGreen,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Image.asset(
              'assets/images/logo_bus.png',
              package: 'sueltito_shared',
              height: 28,
            ),
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.35),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: SueltitoColors.primaryGreen.withOpacity(0.35)),
          ),
          child: Column(
            children: [
              TextField(
                readOnly: true,
                controller: TextEditingController(text: widget.tagUid),
                decoration: _dec('UID del TAG'),
              ),
              const SizedBox(height: 10),

              TextField(
                controller: _docCtrl,
                keyboardType: TextInputType.number,
                decoration: _dec(
                  'Documento Identidad',
                  suffix: IconButton(
                    icon: _loadingBuscar
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.search, color: Colors.black54),
                    onPressed: _loadingBuscar ? null : _buscarConductor,
                  ),
                ),
                onSubmitted: (_) => _buscarConductor(),
              ),
              const SizedBox(height: 10),

              TextField(
                controller: _compleCtrl,
                decoration: _dec('Complemento'),
                onSubmitted: (_) => _buscarConductor(),
              ),

              const SizedBox(height: 10),

              if (_nombre.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: SueltitoColors.primaryGreen.withOpacity(0.25)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_nombre, style: const TextStyle(fontWeight: FontWeight.bold)),
                      if (_celular.isNotEmpty) Text('Cel: $_celular'),
                      if (_correo.isNotEmpty) Text('Correo: $_correo'),
                    ],
                  ),
                ),

              const SizedBox(height: 10),

              TextField(
                controller: _placaCtrl,
                decoration: _dec('Placa'),
              ),
              const SizedBox(height: 10),

              DropdownButtonFormField<String>(
                value: _municipio,
                decoration: _dec('Municipio'),
                items: const [
                  DropdownMenuItem(value: 'LA PAZ', child: Text('La Paz')),
                  DropdownMenuItem(value: 'EL ALTO', child: Text('El Alto')),
                ],
                onChanged: (v) => setState(() => _municipio = v),
              ),
              const SizedBox(height: 10),

              DropdownButtonFormField<String>(
                value: _tipoServicio,
                decoration: _dec('Tipo Servicio'),
                items: const [
                  DropdownMenuItem(value: 'TRUFI ZONAL', child: Text('Trufi Zonal')),
                  DropdownMenuItem(value: 'TRUFI', child: Text('Trufi')),
                  DropdownMenuItem(value: 'MINIBUS/CARRY', child: Text('Minibus/Carry')),
                  DropdownMenuItem(value: 'TAXI', child: Text('Taxi')),
                ],
                onChanged: (v) => setState(() => _tipoServicio = v),
              ),

              const Spacer(),

              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _loadingGuardar ? null : _limpiar,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey.shade600,
                        foregroundColor: SueltitoColors.textWhite,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Limpiar', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SueltitoButton(
                      text: 'Guardar',
                      isLoading: _loadingGuardar,
                      onPressed: _guardar,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
