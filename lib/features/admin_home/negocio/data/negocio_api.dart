import 'package:dio/dio.dart';

class NegocioApi {
  final Dio dio;
  NegocioApi(this.dio);

  Future<Map<String, dynamic>> buscarUsuarioPerfil({
    required String documento,
    required String complemento,
    required String perfil,
  }) async {
    final res = await dio.post(
      '/api/usuario_perfil',
      data: {
        "documento_identidad": documento,
        "complemento": complemento,
        "perfil": perfil,
      },
    );
    final data = res.data;
    return (data is Map) ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> registrarNegocio({
    required String codigoEntidad,
    required String tipoServicio,
    required String nombreServicio,
    required String tipoIdentificador,
    required String identificador,
    required String idUsuario,
    required String idTag,
  }) async {
    final res = await dio.post(
      '/api/negocio/register_negocio',
      data: {
        "codigo_entidad": codigoEntidad,
        "tipo_servicio": tipoServicio,
        "nombre_servicio": nombreServicio,
        "tipo_identificador": tipoIdentificador,
        "identificador": identificador,
        "id_usuario": idUsuario,
        "id_tag": idTag,
      },
    );
    final data = res.data;
    return (data is Map) ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }
}
