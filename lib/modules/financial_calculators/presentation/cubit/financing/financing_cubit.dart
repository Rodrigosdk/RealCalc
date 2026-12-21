import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/financial_calculation.dart';
import 'package:real_calc/core/errors/messages.dart';

import '../../../domain/enum/financial_calculation_target.dart';
import '../../../domain/validation/compound_interest_validator.dart';
import '../../../use_case/financing/i_calculate_financing.dart';

part 'financing_state.dart';

class FinancingCubit extends Cubit<FinancingState> {
  final ICalculateFinancing useCase;

  FinancingCubit(this.useCase) : super(FinancingInitial());

  void calculate(FinancialCalculation params) {
    emit(FinancingLoading());

    try {
      useCase
          .calculate(params)
          .fold(
            (failure) => emit(FinancingError(failure.message.first.message)),
            (value) =>
                emit(FinancingCalculated(value, calculatedFieldOf(params))),
          );
    } on Object catch (error, stackTrace) {
      addError(error, stackTrace);
      emit(FinancingError(UnexpectedErrorMessages.defaultError.message));
    }
  }
}
