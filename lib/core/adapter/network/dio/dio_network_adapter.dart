import 'package:dio/dio.dart';
import 'package:real_calc/core/errors/messages.dart';
import 'package:real_calc/core/seed_works/error.dart';
import 'package:real_calc/core/seed_works/result.dart';

import '../../../seed_works/network.dart';

class DioNetworkAdapter implements Network {
  final Dio _dio;

  DioNetworkAdapter(this._dio);

  @override
  Future<Result<ErrorMessages, T>> get<T>(String url) {
    return _request<T>(() => _dio.get(url));
  }

  /// Separa a falha em três tipos: sem conexão ou timeout
  /// ([ServerErrorMessages.connectionError]), resposta HTTP com erro
  /// ([ServerErrorMessages.httpError]) e dado em formato inesperado
  /// ([ServerErrorMessages.invalidResponse]).
  Future<Result<ErrorMessages, T>> _request<T>(
    Future<Response<dynamic>> Function() call,
  ) async {
    try {
      final data = (await call()).data;
      if (data is T) return SuccessResult<ErrorMessages, T>(data);
      return FailureResult<ErrorMessages, T>(
        ServerErrorMessages.invalidResponse,
      );
    } on DioException catch (error) {
      return FailureResult<ErrorMessages, T>(_messageFor(error));
    } on FormatException {
      return FailureResult<ErrorMessages, T>(
        ServerErrorMessages.invalidResponse,
      );
    } on TypeError {
      return FailureResult<ErrorMessages, T>(
        ServerErrorMessages.invalidResponse,
      );
    }
  }

  ServerErrorMessages _messageFor(DioException error) {
    // O Dio embrulha o JSON que não decodifica numa DioException.
    if (error.error is FormatException || error.error is TypeError) {
      return ServerErrorMessages.invalidResponse;
    }
    // Os demais tipos (sem rede, timeouts, certificado, cancelamento e o
    // `unknown` de um SocketException) são falha de conexão.
    return error.type == DioExceptionType.badResponse
        ? ServerErrorMessages.httpError
        : ServerErrorMessages.connectionError;
  }
}
