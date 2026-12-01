import 'package:dio/dio.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_calc/core/module.dart';

void main() {
  setUp(() => Modular.init(CoreModule()));
  tearDown(Modular.destroy);

  test('o Dio registrado tem os timeouts de conexão e de resposta', () {
    final options = Modular.get<Dio>().options;

    expect(options.connectTimeout, const Duration(seconds: 10));
    expect(options.receiveTimeout, const Duration(seconds: 20));
  });
}
