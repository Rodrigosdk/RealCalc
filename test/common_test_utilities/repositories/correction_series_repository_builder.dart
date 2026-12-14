import 'dart:async';

import 'package:mocktail/mocktail.dart';
import 'package:real_calc/core/seed_works/error.dart';
import 'package:real_calc/core/seed_works/result.dart';
import 'package:real_calc/modules/value_correction/domain/entities/series_point.dart';
import 'package:real_calc/modules/value_correction/domain/enum/correction_index.dart';
import 'package:real_calc/modules/value_correction/domain/repositories/i_correction_series_repository.dart';

import '../mocks.dart';

typedef SeriesResult = Result<ErrorMessages, List<SeriesPoint>>;

class CorrectionSeriesRepositoryBuilder {
  final _mock = MockCorrectionSeriesRepository();

  ICorrectionSeriesRepository build() {
    return _mock;
  }

  /// Sem [index], [start] ou [end], responde a qualquer valor.
  void returns(
    List<SeriesPoint> series, {
    CorrectionIndex? index,
    DateTime? start,
    DateTime? end,
  }) {
    when(() => _getSeries(index: index, start: start, end: end)).thenAnswer(
      (_) async => SuccessResult<ErrorMessages, List<SeriesPoint>>(series),
    );
  }

  void fails(ErrorMessages error) {
    when(_getSeries).thenAnswer(
      (_) async => FailureResult<ErrorMessages, List<SeriesPoint>>(error),
    );
  }

  void throws(Object error) {
    when(_getSeries).thenThrow(error);
  }

  /// Cada chamada fica pendente até o teste completá-la.
  List<Completer<SeriesResult>> returnsPending() {
    final pending = <Completer<SeriesResult>>[];
    when(_getSeries).thenAnswer((_) {
      final completer = Completer<SeriesResult>();
      pending.add(completer);
      return completer.future;
    });
    return pending;
  }

  void verifyCalled(int times) {
    verify(_getSeries).called(times);
  }

  void verifyNeverCalled() {
    verifyNever(_getSeries);
  }

  Future<SeriesResult> _getSeries({
    CorrectionIndex? index,
    DateTime? start,
    DateTime? end,
  }) {
    return _mock.getSeries(
      index: index ?? any(named: 'index'),
      start: start ?? any(named: 'start'),
      end: end ?? any(named: 'end'),
    );
  }
}
