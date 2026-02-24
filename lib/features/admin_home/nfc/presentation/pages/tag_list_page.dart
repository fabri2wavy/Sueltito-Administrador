import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sueltito_shared/sueltito_shared.dart';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class TagListPage extends StatefulWidget {
  const TagListPage({super.key});

  @override
  State<TagListPage> createState() => _TagListPageState();
}

class _TagListPageState extends State<TagListPage> {
  late final Dio _dio;
  List<dynamic> _tags = [];
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _dio = Dio(
      BaseOptions(
        baseUrl:
            dotenv.env['API_BASE_URL'] ?? 'https://backend-sueltito.vercel.app',
        connectTimeout: const Duration(seconds: 15),
      ),
    );
    _cargarTags();
  }

  Future<void> _cargarTags() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final response = await _dio.get('/api/tags');
      final data = response.data;

      if (data['continuar_flujo'] == true) {
        setState(() {
          _tags = data['data'] ?? [];
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage =
              data['mensaje'] ?? 'Error desconocido al cargar tags.';
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Error al conectar con el servidor.\nVerifica tu conexión a internet.';
      });
      debugPrint("Error Dio: $e");
    }
  }

  void _mostrarDetalle(Map<String, dynamic> tag) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.4),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        child: _TagDetailPopup(tagListData: tag, dio: _dio),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SueltitoColors.backgroundGreen,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: SueltitoColors.primaryGreen,
          ),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Listado de Tags',
          style: TextStyle(
            color: SueltitoColors.primaryGreen,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: SueltitoColors.primaryGreen),
            onPressed: _cargarTags,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: SueltitoColors.primaryGreen),
      );
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 60, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: SueltitoColors.primaryGreen,
              ),
              onPressed: _cargarTags,
              child: const Text(
                "Reintentar",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
    }

    if (_tags.isEmpty) {
      return const Center(child: Text("No hay tags registrados."));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _tags.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final tag = _tags[index];
        final nombreCompleto =
            "${tag['nombre'] ?? ''} ${tag['primer_apellido'] ?? ''}".trim();

        return _TagItem(
          numero: (index + 1).toString(),
          identificador: tag['identificador'] ?? 'Sin Placa/ID',
          nombre: nombreCompleto.isNotEmpty
              ? nombreCompleto
              : 'Sin Propietario',
          onTap: () => _mostrarDetalle(tag),
        );
      },
    );
  }
}

class _TagItem extends StatelessWidget {
  final String numero;
  final String identificador;
  final String nombre;
  final VoidCallback onTap;

  const _TagItem({
    required this.numero,
    required this.identificador,
    required this.nombre,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: SueltitoColors.primaryGreen.withOpacity(0.35),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Text(
              numero,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: SueltitoColors.primaryGreen,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  identificador,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: SueltitoColors.textBlack,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  nombre,
                  style: TextStyle(
                    color: SueltitoColors.textBlack.withOpacity(0.6),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.visibility_outlined,
              color: SueltitoColors.primaryGreen,
            ),
            onPressed: onTap,
          ),
        ],
      ),
    );
  }
}

class _TagDetailPopup extends StatefulWidget {
  final Map<String, dynamic> tagListData;
  final Dio dio;

  const _TagDetailPopup({required this.tagListData, required this.dio});

  @override
  State<_TagDetailPopup> createState() => _TagDetailPopupState();
}

class _TagDetailPopupState extends State<_TagDetailPopup> {
  // Solo necesitamos la variable para guardar la data, el resto se eliminó
  Map<String, dynamic>? _detailData;

  @override
  void initState() {
    super.initState();
    _fetchDetalleNfc();
  }

  Future<void> _fetchDetalleNfc() async {
    try {
      final idTag = widget.tagListData['id_tag'];

      final response = await widget.dio.get('/api/tag/$idTag');
      final data = response.data;

      if (data['continuar_flujo'] == true) {
        setState(() {
          _detailData = data['data'];
        });
      }
    } catch (e) {
      // Solo lo imprimimos en consola, la UI ya no muestra errores
      debugPrint("Error al consultar detalle del NFC: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final listData = widget.tagListData;
    final nombreCompleto =
        "${listData['nombre'] ?? ''} ${listData['primer_apellido'] ?? ''}"
            .trim();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: SueltitoColors.primaryGreen, width: 2),
        boxShadow: [
          BoxShadow(
            color: SueltitoColors.primaryGreen.withOpacity(0.2),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Información del NFC",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: SueltitoColors.primaryGreen,
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.close, color: Colors.grey),
                onPressed: () => context.pop(),
              ),
            ],
          ),
          const Divider(height: 10, thickness: 1),
          const SizedBox(height: 15),

          _InfoRow(
            label: "IDENTIFICADOR:",
            value: listData['identificador']?.toString() ?? '-',
          ),
          _InfoRow(
            label: "PROPIETARIO:",
            value: nombreCompleto.isNotEmpty ? nombreCompleto : '-',
          ),
          _InfoRow(
            label: "CELULAR:",
            value: listData['celular']?.toString() ?? '-',
          ),
          _InfoRow(
            label: "CORREO:",
            value: listData['correo']?.toString() ?? '-',
          ),

          const SizedBox(height: 10),
          const Divider(height: 10, thickness: 1, color: Colors.black12),
          const SizedBox(height: 25),
          SizedBox(
            width: double.infinity,
            child: SueltitoButton(
              text: "Cerrar",
              onPressed: () => context.pop(),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.black54,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.left,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: SueltitoColors.textBlack,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
