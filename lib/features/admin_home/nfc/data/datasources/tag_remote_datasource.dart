import 'package:dio/dio.dart';
import '../models/tag_register_dto.dart';
import '../models/tag_register_response.dart';

class TagRemoteDataSource {
  final Dio dio;
  TagRemoteDataSource(this.dio);

  Future<TagRegisterResponse> register(TagRegisterDto dto) async {
    final res = await dio.post('/tag/register', data: dto.toJson());

    final data = res.data;
    if (data is Map<String, dynamic>) {
      return TagRegisterResponse.fromJson(data);
    }
    throw Exception('Respuesta inválida del servidor');
  }
}
