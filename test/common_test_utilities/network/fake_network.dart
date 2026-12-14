import 'package:real_calc/core/errors/messages.dart';
import 'package:real_calc/core/seed_works/error.dart';
import 'package:real_calc/core/seed_works/network.dart';
import 'package:real_calc/core/seed_works/result.dart';

/// Rede sem conexão: registra as URLs pedidas e nunca cria um `HttpClient`.
class FakeNetwork implements Network {
  final requestedUrls = <String>[];

  @override
  Future<Result<ErrorMessages, T>> get<T>(String url) async {
    requestedUrls.add(url);
    return FailureResult<ErrorMessages, T>(ServerErrorMessages.connectionError);
  }
}
