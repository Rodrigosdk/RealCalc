import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:real_calc/core/errors/messages.dart';

import '../../../domain/enum/correction_index.dart';
import '../../../domain/repositories/i_correction_series_repository.dart';
import '../../../use_cases/i_calculate_value_correction.dart';
import 'request_parsing/i_value_correction_request_parser.dart';
import 'request_validation/i_value_correction_request_validator.dart';
import 'value_correction_state.dart';

class ValueCorrectionCubit extends Cubit<ValueCorrectionState> {
  final ICorrectionSeriesRepository _seriesRepository;
  final ICalculateValueCorrection _calculateValueCorrection;
  final IValueCorrectionRequestParser _requestParser;
  final IValueCorrectionRequestValidator _requestValidator;

  ValueCorrectionCubit(
    this._seriesRepository,
    this._calculateValueCorrection,
    this._requestParser,
    this._requestValidator,
  ) : super(ValueCorrectionInitial());

  /// Identifica o cálculo mais recente: respostas de um cálculo anterior (ou de
  /// antes de um [reset]) chegam atrasadas e são descartadas.
  int _request = 0;

  Future<void> calculate({
    required CorrectionIndex index,
    required String initialDate,
    required String finalDate,
    required String percentage,
    required String value,
  }) async {
    final request = ++_request;
    emit(ValueCorrectionLoading());

    try {
      await _calculate(
        request,
        index: index,
        initialDate: initialDate,
        finalDate: finalDate,
        percentage: percentage,
        value: value,
      );
    } on Object catch (error, stackTrace) {
      addError(error, stackTrace);
      _emitIfCurrent(
        request,
        ValueCorrectionError(UnexpectedErrorMessages.defaultError.message),
      );
    }
  }

  Future<void> _calculate(
    int request, {
    required CorrectionIndex index,
    required String initialDate,
    required String finalDate,
    required String percentage,
    required String value,
  }) async {
    final params = _requestParser.parse(
      index: index,
      initialDate: initialDate,
      finalDate: finalDate,
      percentage: percentage,
      value: value,
    );
    if (params == null) {
      emit(
        ValueCorrectionError(
          ValueCorrectionValidationMessage.invalidPeriodInput.message,
        ),
      );
      return;
    }

    final validationMessage = _requestValidator.validate(
      index: index,
      params: params,
    );
    if (validationMessage != null) {
      emit(ValueCorrectionError(validationMessage));
      return;
    }

    final seriesResult = await _seriesRepository.getSeries(
      index: index,
      start: params.period.initial,
      end: params.period.end,
    );
    // Um cálculo mais recente (ou um reset) já está a caminho.
    if (isClosed || request != _request) return;

    final seriesError = seriesResult.getErrorOrNull();
    if (seriesError != null) {
      emit(ValueCorrectionError(seriesError.message));
      return;
    }

    final result = _calculateValueCorrection.call(
      params: params,
      series: seriesResult.getOrNull() ?? const [],
      type: index.kind,
    );

    result.fold(
      (failure) => emit(ValueCorrectionError(failure.message.first.message)),
      (value) => emit(ValueCorrectionCalculated(value)),
    );
  }

  void reset() {
    _request++;
    emit(ValueCorrectionInitial());
  }

  void _emitIfCurrent(int request, ValueCorrectionState state) {
    if (!isClosed && request == _request) emit(state);
  }
}
