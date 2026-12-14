import 'dart:math';

import 'package:real_calc/core/errors/failures.dart';
import 'package:real_calc/core/seed_works/result.dart';

import '../../domain/entities/financial_calculation.dart';
import '../../domain/validation/calculation_limits.dart';
import '../../domain/validation/solving.dart';
import '../../domain/enum/financial_calculation_target.dart';
import '../../domain/validation/compound_interest_validator.dart';
import 'calculate_future_value_verify.dart';
import 'i_calculate_future_value.dart';

class CalculateFutureValue implements ICalculateFutureValue {
  final _verify = const CalculateFutureValueVerify();

  @override
  Result<Failure, FinancialCalculation> calculate(FinancialCalculation params) {
    return _calculate(params).flatMap(
      (result) => ensureWithinLimits(
        result,
        calculated: detectCompoundInterestTarget(params).getOrNull(),
      ),
    );
  }

  Result<Failure, FinancialCalculation> _calculate(
    FinancialCalculation params,
  ) {
    final calculations = {
      FinancialCalculationTarget.finalValue: _calculateFinalValue,
      FinancialCalculationTarget.interestRate: _calculateRate,
      FinancialCalculationTarget.periods: _calculatePeriods,
      FinancialCalculationTarget.initialValue: _calculateInitialValue,
    };

    return detectCompoundInterestTarget(
      params,
    ).flatMap((target) => calculations[target]!(params));
  }

  Result<Failure, FinancialCalculation> _calculateFinalValue(
    FinancialCalculation params,
  ) {
    final calc =
        params.initialValue *
        pow(1 + params.rate / 100, params.periods).toDouble();

    final parse = params.copyWith(finalValue: calc);

    return SuccessResult<Failure, FinancialCalculation>(parse);
  }

  Result<Failure, FinancialCalculation> _calculateRate(
    FinancialCalculation params,
  ) {
    return _verify.verifyRate(params).flatMap((params) {
      final calc =
          (pow(
                params.finalValue / params.initialValue,
                1 / params.periods,
              ).toDouble() -
              1) *
          100;
      final parse = params.copyWith(rate: calc);

      return SuccessResult<Failure, FinancialCalculation>(parse);
    });
  }

  Result<Failure, FinancialCalculation> _calculatePeriods(
    FinancialCalculation params,
  ) {
    final growth = log(1 + params.rate / 100);
    double periodsFor(double value) {
      return log(value / params.initialValue) / growth;
    }

    return periodsFromMoney(
      value: params.finalValue,
      periodsFor: periodsFor,
    ).flatMap(
      (periods) =>
          _verify.verifyCalculatedPeriods(params.copyWith(periods: periods)),
    );
  }

  Result<Failure, FinancialCalculation> _calculateInitialValue(
    FinancialCalculation params,
  ) {
    final calc =
        params.finalValue /
        pow(1 + params.rate / 100, params.periods).toDouble();

    final parse = params.copyWith(initialValue: calc);

    return SuccessResult<Failure, FinancialCalculation>(parse);
  }
}
