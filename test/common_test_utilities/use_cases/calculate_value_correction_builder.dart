import 'package:mocktail/mocktail.dart';
import 'package:real_calc/core/errors/failures.dart';
import 'package:real_calc/core/seed_works/result.dart';
import 'package:real_calc/modules/value_correction/domain/entities/value_correction.dart';
import 'package:real_calc/modules/value_correction/domain/enum/series_kind.dart';
import 'package:real_calc/modules/value_correction/use_cases/i_calculate_value_correction.dart';

import '../mocks.dart';

class CalculateValueCorrectionBuilder {
  final _mock = MockCalculateValueCorrection();

  ICalculateValueCorrection build() {
    return _mock;
  }

  void returns(ValueCorrection result) {
    when(_call).thenReturn(SuccessResult<Failure, ValueCorrection>(result));
  }

  /// Devolve os próprios parâmetros recebidos, sem calcular.
  void returnsParams() {
    when(_call).thenAnswer(
      (invocation) => SuccessResult<Failure, ValueCorrection>(
        invocation.namedArguments[#params] as ValueCorrection,
      ),
    );
  }

  void throws(Object error) {
    when(_call).thenThrow(error);
  }

  /// Confere que houve uma só chamada, com [type], e devolve os parâmetros.
  ValueCorrection verifyCalledWith(SeriesKind type) {
    return verify(
          () => _mock.call(
            params: captureAny(named: 'params'),
            series: any(named: 'series'),
            type: type,
          ),
        ).captured.single
        as ValueCorrection;
  }

  Result<Failure, ValueCorrection> _call() {
    return _mock.call(
      params: any(named: 'params'),
      series: any(named: 'series'),
      type: any(named: 'type'),
    );
  }
}
