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
      FinancialCalculationTarget.interestRate: (params) {
        return _verify.verifyRate(params).flatMap(_calculateRate);
      },
      FinancialCalculationTarget.periods: _calculatePeriods,
      FinancialCalculationTarget.initialValue: _calculateInitialValue,
    };

    return detectCompoundInterestTarget(
      params,
    ).flatMap((target) => calculations[target]!(params));
  }

  /// Calcula o Valor Futuro (VF):
  /// VF = VP * (1 + i)^n
  Result<Failure, FinancialCalculation> _calculateFinalValue(
    FinancialCalculation params,
  ) {
    final vp = params.initialValue;
    final i = (params.rate / 100);
    final n = params.periods;

    final calc = vp * pow(1 + i, n).toDouble();

    final parse = params.copyWith(finalValue: calc);

    return SuccessResult<Failure, FinancialCalculation>(parse);
  }

  /// Calcula o Valor Presente (VP):
  /// VP = VF / (1 + i)^n
  Result<Failure, FinancialCalculation> _calculateInitialValue(
    FinancialCalculation params,
  ) {
    final vf = params.finalValue;
    final i = params.rate / 100;
    final n = params.periods;

    final calc = vf / pow(1 + i, n).toDouble();

    final parse = params.copyWith(initialValue: calc);

    return SuccessResult<Failure, FinancialCalculation>(parse);
  }

  /// Calcula a Taxa de Juros (i):
  /// i = (VF / VP)^(1 / n) - 1
  Result<Failure, FinancialCalculation> _calculateRate(
    FinancialCalculation params,
  ) {
    final vf = params.finalValue;
    final vp = params.initialValue;
    final n = params.periods;

    final monthlyFactor = pow(vf / vp, 1 / n).toDouble();
    final i = monthlyFactor - 1;

    return SuccessResult<Failure, FinancialCalculation>(
      params.copyWith(rate: i * 100),
    );
  }

  /// Calcula a quantidade de Meses (n):
  /// n = log(VF / VP) / log(1 + i)
  Result<Failure, FinancialCalculation> _calculatePeriods(
    FinancialCalculation params,
  ) {
    return periodsFromMoney(
          value: params.finalValue,
          periodsFor: (vf) => _periodsFor(params.copyWith(finalValue: vf)),
        )
        .map((n) => params.copyWith(periods: n))
        .flatMap(_verify.verifyCalculatedPeriods);
  }

  double _periodsFor(FinancialCalculation params) {
    final vp = params.initialValue;
    final vf = params.finalValue;
    final i = params.rate / 100;

    return log(vf / vp) / log(1 + i);
  }
}
