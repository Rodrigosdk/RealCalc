import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:real_calc/core/adapter/network/dio/dio_network_adapter.dart';
import 'package:real_calc/core/errors/messages.dart';
import 'package:real_calc/core/seed_works/error.dart';
import 'package:real_calc/core/seed_works/result.dart';

class MockDio extends Mock implements Dio {}

void main() {
  late MockDio dio;
  late DioNetworkAdapter adapter;

  setUp(() {
    dio = MockDio();
    adapter = DioNetworkAdapter(dio);
  });

  test('get retorna sucesso com o payload da resposta', () async {
    when(() => dio.get<dynamic>('/selic')).thenAnswer(
      (_) async => Response<dynamic>(
        data: {'valor': '10.50'},
        requestOptions: RequestOptions(path: '/selic'),
      ),
    );

    final result = await adapter.get<Map<String, dynamic>>('/selic');

    expect(result, isA<SuccessResult<ErrorMessages, Map<String, dynamic>>>());
    expect(result.getOrNull(), {'valor': '10.50'});
    verify(() => dio.get<dynamic>('/selic')).called(1);
  });

  RequestOptions options() {
    return RequestOptions(path: '/selic');
  }

  Future<ErrorMessages?> failWith(Object error) async {
    when(() => dio.get<dynamic>('/selic')).thenThrow(error);
    final result = await adapter.get<Map<String, dynamic>>('/selic');
    expect(result.isError, isTrue);
    return result.getErrorOrNull();
  }

  group('sem conexão ou timeout vira erro de conexão', () {
    for (final type in DioExceptionType.values.where(
      (type) => type != DioExceptionType.badResponse,
    )) {
      test(type.name, () async {
        expect(
          await failWith(DioException(requestOptions: options(), type: type)),
          ServerErrorMessages.connectionError,
        );
      });
    }
  });

  for (final status in [404, 500, 503]) {
    test('resposta HTTP $status vira erro do servidor', () async {
      expect(
        await failWith(
          DioException.badResponse(
            statusCode: status,
            requestOptions: options(),
            response: Response<dynamic>(
              statusCode: status,
              requestOptions: options(),
            ),
          ),
        ),
        ServerErrorMessages.httpError,
      );
    });
  }

  test('JSON que não decodifica vira resposta inválida', () async {
    expect(
      await failWith(
        DioException(
          requestOptions: options(),
          error: const FormatException('Unexpected character'),
        ),
      ),
      ServerErrorMessages.invalidResponse,
    );
  });

  test('FormatException fora do Dio vira resposta inválida', () async {
    expect(
      await failWith(const FormatException('Unexpected character')),
      ServerErrorMessages.invalidResponse,
    );
  });

  test('erro de cast vira resposta inválida', () async {
    Object castError;
    try {
      (Object() as dynamic) as String;
      fail('o cast deveria falhar');
    } on TypeError catch (error) {
      castError = error;
    }
    expect(await failWith(castError), ServerErrorMessages.invalidResponse);
  });

  test('resposta em formato inesperado vira resposta inválida', () async {
    when(() => dio.get<dynamic>('/selic')).thenAnswer(
      (_) async => Response<dynamic>(
        data: 'resposta inesperada',
        requestOptions: options(),
      ),
    );

    final result = await adapter.get<Map<String, dynamic>>('/selic');

    expect(result.isError, isTrue);
    expect(result.getErrorOrNull(), ServerErrorMessages.invalidResponse);
  });
}
