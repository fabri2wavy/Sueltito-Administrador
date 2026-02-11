import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:sueltito_shared/sueltito_shared.dart';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../../../../admin_home/nfc/infra/nfc_service.dart';

class NegocioCheckTagPage extends StatefulWidget {
  const NegocioCheckTagPage({super.key});

  @override
  State<NegocioCheckTagPage> createState() => _NegocioCheckTagPageState();
}

class _NegocioCheckTagPageState extends State<NegocioCheckTagPage> {
  final _nfc = NfcService();
  late final Dio _dio;

  final _uidCtrl = TextEditingController();

  bool _loading = false;
  bool _tagExiste = false;

  // ✅ nuevo: id_tag que viene del backend
  String _idTag = '';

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
    _uidCtrl.dispose();
    super.dispose();
  }

  void _setLoading(bool v) {
    if (!mounted) return;
    setState(() => _loading = v);
  }

  String _uidConDosPuntos(String uid) {
    uid = uid.replaceAll(':', '').toUpperCase();
    final b = StringBuffer();
    for (int i = 0; i + 1 < uid.length; i += 2) {
      b.write(uid.substring(i, i + 2));
      if (i + 2 < uid.length) b.write(':');
    }
    return b.toString();
  }

  Future<void> _leerYVerificar() async {
    if (_loading) return;

    _setLoading(true);
    setState(() {
      _tagExiste = false;
      _idTag = '';
    });

    try {
      final res = await _nfc.pollAndRead(timeout: const Duration(seconds: 20));
      final uid = _uidConDosPuntos(res.tag.id);
      _uidCtrl.text = uid;

      final idTag = await _obtenerIdTagSiExiste(uid);

      if (!mounted) return;

      if (idTag != null && idTag.isNotEmpty) {
        setState(() {
          _tagExiste = true;
          _idTag = idTag;
        });
        HapticFeedback.mediumImpact();
      } else {
        setState(() {
          _tagExiste = false;
          _idTag = '';
        });
        HapticFeedback.selectionClick();
        _mostrarModalNoRegistrado();
      }
    } catch (_) {
      if (!mounted) return;
      HapticFeedback.lightImpact();
      _mostrarModalMensaje('No se pudo leer/verificar el TAG. Reintenta.');
    } finally {
      _setLoading(false);
    }
  }

  /// ✅ devuelve id_tag si existe, null si no existe
  Future<String?> _obtenerIdTagSiExiste(String tagUidConDosPuntos) async {
    try {
      final r = await _dio.get('/api/tag/$tagUidConDosPuntos');
      final data = r.data;

      if (data is Map) {
        final ok = data['continuar_flujo'] == true;
        if (!ok) return null;

        final d = data['data'];
        if (d is Map) {
          final idTag = d['id']?.toString();
          if (idTag != null && idTag.trim().isNotEmpty) return idTag.trim();
        }
      }
      return null;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final body = e.response?.data;

      if (status == 404) return null;

      if (body is Map) {
        final msg = body['mensaje']?.toString();
        if (msg != null && msg.isNotEmpty) {
          _mostrarModalMensaje(msg);
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  void _limpiar() {
    _uidCtrl.clear();
    setState(() {
      _tagExiste = false;
      _idTag = '';
    });
  }

  void _siguiente() {
    if (_loading) return;

    final uid = _uidCtrl.text.trim();
    if (uid.isEmpty) return;
    if (!_tagExiste || _idTag.isEmpty) return;

    context.push('/negocio/register?tag_uid=$uid&id_tag=$_idTag');
  }

  void _mostrarModalNoRegistrado() {
    _mostrarModalMensaje('El TAG no se encuentra registrado.');
  }

  void _mostrarModalMensaje(String mensaje) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.95),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: SueltitoColors.primaryGreen.withOpacity(0.35)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Spacer(),
                    InkWell(
                      onTap: () => Navigator.of(ctx).pop(),
                      child: const Icon(Icons.close, color: Colors.red, size: 22),
                    ),
                  ],
                ),
                Image.asset(
                  'assets/images/logo_bus.png',
                  package: 'sueltito_shared',
                  height: 36,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Notificación',
                  style: TextStyle(
                    color: SueltitoColors.primaryGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: SueltitoColors.primaryGreen.withOpacity(0.35)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 46, color: Colors.orange),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          mensaje,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: SueltitoColors.textBlack,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  InputDecoration _dec(String hint) => InputDecoration(
        hintText: hint,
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

  @override
  Widget build(BuildContext context) {
    final puedeSeguir = _tagExiste && _idTag.isNotEmpty && !_loading;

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
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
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
                controller: _uidCtrl,
                readOnly: true,
                decoration: _dec('UID del TAG'),
              ),
              const SizedBox(height: 18),

              Expanded(
                child: Center(
                  child: InkWell(
                    onTap: _loading ? null : _leerYVerificar,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: SueltitoColors.primaryGreen.withOpacity(0.35)),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.nfc_rounded, size: 90, color: Colors.black),
                          const SizedBox(height: 10),
                          if (_loading)
                            const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else
                            Text(
                              _tagExiste ? 'TAG verificado ✅' : 'Toca para leer NFC',
                              style: TextStyle(
                                color: _tagExiste ? SueltitoColors.primaryGreen : SueltitoColors.textBlack,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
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
                      child: const Text("Limpiar", style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SueltitoButton(
                      text: 'Siguiente',
                      isLoading: _loading,
                      onPressed: puedeSeguir ? _siguiente : () {},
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
