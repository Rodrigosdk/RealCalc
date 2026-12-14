import 'package:flutter_test/flutter_test.dart';
import 'package:real_calc/core/seed_works/result.dart';

void main() {
  group('Result - flatMap', () {
    test('sucesso segue para a próxima operação', () {
      final result = SuccessResult<String, int>(
        2,
      ).flatMap((value) => SuccessResult<String, String>('valor $value'));

      expect(result.getOrNull(), 'valor 2');
    });

    test('sucesso devolve a falha da próxima operação', () {
      final result = SuccessResult<String, int>(
        2,
      ).flatMap((_) => FailureResult<String, String>('erro'));

      expect(result.getErrorOrNull(), 'erro');
    });

    test('falha é repassada sem chamar a próxima operação', () {
      var called = false;

      final result = FailureResult<String, int>('erro').flatMap((value) {
        called = true;
        return SuccessResult<String, String>('valor $value');
      });

      expect(result.getErrorOrNull(), 'erro');
      expect(called, isFalse);
    });
  });
}
