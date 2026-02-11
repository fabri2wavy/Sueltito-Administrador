import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:sueltito_shared/sueltito_shared.dart';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../../infra/nfc_service.dart';

class NfcRegisterPage extends StatefulWidget {
  const NfcRegisterPage({super.key});

  @override
  State<NfcRegisterPage> createState() => _NfcRegisterPageState();
}

class _NfcRegisterPageState extends State<NfcRegisterPage> {
  final _nfc = NfcService();
  late final Dio _dio;

  final _identificadorCtrl = TextEditingController(); // UID
  final _tipoChipCtrl = TextEditingController(); // STANDARD
  final _infoCtrl = TextEditingController(); // info adicional

  bool _loading = false;
  String _status = 'Listo para registrar';
  Color _statusColor = SueltitoColors.primaryGreen;

  @override
  void initState() {
    super.initState();
    _dio = Dio(
      BaseOptions(
        baseUrl: dotenv.env['API_BASE_URL'] ?? 'https://backend-sueltito.vercel.app',
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: <String, dynamic>{'Content-Type': 'application/json'},
      ),
    );
  }

  @override
  void dispose() {
    _identificadorCtrl.dispose();
    _tipoChipCtrl.dispose();
    _infoCtrl.dispose();
    super.dispose();
  }

  void _setLoading(bool v) {
    if (!mounted) return;
    setState(() => _loading = v);
  }

  void _setStatus(String msg, {Color? color}) {
    if (!mounted) return;
    setState(() {
      _status = msg;
      _statusColor = color ?? SueltitoColors.primaryGreen;
    });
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

  String _uidConDosPuntos(String uid) {
    uid = uid.replaceAll(':', '').toUpperCase();
    final b = StringBuffer();
    for (int i = 0; i + 1 < uid.length; i += 2) {
      b.write(uid.substring(i, i + 2));
      if (i + 2 < uid.length) b.write(':');
    }
    return b.toString();
  }

  Future<void> _leerNfc() async {
    if (_loading) return;

    _setLoading(true);
    _setStatus('Acerca el celular al NFC...', color: SueltitoColors.primaryGreen);

    try {
      final res = await _nfc.pollAndRead(timeout: const Duration(seconds: 20));

      final uidFmt = _uidConDosPuntos(res.tag.id);
      _identificadorCtrl.text = uidFmt;

      // tipo_chip = STANDARD (como pediste)
      _tipoChipCtrl.text = res.tag.standard.toString().trim();

      // informacion_adicional = capacity + ATQA + SAK
      final cap = res.tag.ndefCapacity.toString();
      final atqa = res.tag.atqa.toString();
      final sak = res.tag.sak.toString();
      _infoCtrl.text = 'capacidad:$cap, atqa:$atqa, sak:$sak';

      _setStatus('NFC leído ✅', color: SueltitoColors.primaryGreen);
      HapticFeedback.mediumImpact();

      // DEBUG TEMPORAL (borra cuando ya no lo necesites)
      debugPrint("========== NFC DEBUG ==========");
      debugPrint("UID: ${res.tag.id}");
      debugPrint("TYPE: ${res.tag.type}");
      debugPrint("STANDARD: ${res.tag.standard}");
      debugPrint("NDEF available: ${res.tag.ndefAvailable}");
      debugPrint("NDEF writable: ${res.tag.ndefWritable}");
      debugPrint("NDEF capacity: ${res.tag.ndefCapacity}");
      debugPrint("ATQA: ${res.tag.atqa}");
      debugPrint("SAK: ${res.tag.sak}");
      debugPrint("================================");
    } catch (_) {
      _setStatus('No se pudo leer. Acerca más el celular.', color: SueltitoColors.primaryYellow);
      HapticFeedback.lightImpact();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _registrar() async {
    if (_loading) return;

    final uid = _identificadorCtrl.text.trim();
    final tipoChip = _tipoChipCtrl.text.trim();
    final info = _infoCtrl.text.trim();

    if (uid.isEmpty) {
      _setStatus('Primero lee el NFC para obtener el identificador.', color: SueltitoColors.primaryYellow);
      return;
    }
    if (tipoChip.isEmpty) {
      _setStatus('No se detectó el tipo de chip. Vuelve a leer el NFC.', color: SueltitoColors.primaryYellow);
      return;
    }

    _setLoading(true);
    _setStatus('Registrando en servidor...', color: SueltitoColors.primaryGreen);

    try {
      final body = <String, dynamic>{
        "tag_uid": uid,
        "tipo_chip": tipoChip,
        "informacion_adicional": info,
      };

      final res = await _dio.post('/api/tag/register', data: body);

      final data = res.data;
      bool continuarFlujo = false;
      String mensaje = 'Respuesta del servidor';

      if (data is Map) {
        continuarFlujo = data['continuar_flujo'] == true;
        final msg = data['mensaje'];
        if (msg != null) mensaje = msg.toString();
      }

      if (continuarFlujo) {
        _setStatus(mensaje, color: SueltitoColors.primaryGreen);
        HapticFeedback.mediumImpact();
      } else {
        _setStatus(mensaje, color: SueltitoColors.primaryYellow);
        HapticFeedback.selectionClick();
      }
    } on DioException catch (e) {
      final data = e.response?.data;

      if (data is Map) {
        final msg = data["mensaje"]?.toString();
        final ok = data["continuar_flujo"] == true;

        if (msg != null && msg.isNotEmpty) {
          _setStatus(
            msg,
            color: ok ? SueltitoColors.primaryGreen : SueltitoColors.primaryYellow,
          );
          HapticFeedback.selectionClick();
          return;
        }
      }

      debugPrint('Dio error: ${e.message}');
      debugPrint('Status: ${e.response?.statusCode}');
      debugPrint('Data: ${e.response?.data}');

      _setStatus('Error al registrar. Reintenta.', color: SueltitoColors.primaryYellow);
      HapticFeedback.lightImpact();
    } catch (_) {
      _setStatus('Error al registrar. Reintenta.', color: SueltitoColors.primaryYellow);
      HapticFeedback.lightImpact();
    } finally {
      _setLoading(false);
    }
  }

  void _limpiar() {
    _identificadorCtrl.clear();
    _tipoChipCtrl.clear();
    _infoCtrl.clear();
    _setStatus('Campos limpiados', color: SueltitoColors.primaryGreen);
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
          'Tarjetas Contacto',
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
              height: 26,
            ),
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.55),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _statusColor.withOpacity(0.35)),
              ),
              child: Row(
                children: [
                  if (_loading)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    Icon(Icons.info_outline, color: _statusColor),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _status,
                      style: const TextStyle(
                        color: SueltitoColors.textBlack,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: SingleChildScrollView(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: SueltitoColors.primaryGreen.withOpacity(0.35)),
                  ),
                  child: Column(
                    children: [
                      TextField(
                        controller: _identificadorCtrl,
                        readOnly: true,
                        decoration: _dec(
                          'Identificador',
                          suffix: IconButton(
                            tooltip: 'Leer NFC',
                            icon: const Icon(Icons.nfc_rounded, color: SueltitoColors.primaryGreen),
                            onPressed: _loading ? null : _leerNfc,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _tipoChipCtrl,
                        readOnly: true,
                        decoration: _dec('Tipo chip'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _infoCtrl,
                        readOnly: true,
                        maxLines: 6,
                        decoration: _dec('Información Adicional'),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _loading ? null : _limpiar,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.grey.shade600,
                                foregroundColor: SueltitoColors.textWhite,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              child: const Text(
                                "Limpiar",
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SueltitoButton(
                              text: 'Registrar',
                              isLoading: _loading,
                              onPressed: _registrar,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: _loading ? null : _leerNfc,
                        child: const Text(
                          'Leer NFC',
                          style: TextStyle(
                            color: SueltitoColors.primaryGreen,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
