import 'dart:math';

import 'package:real_calc/core/errors/failures.dart';
import 'package:real_calc/core/seed_works/result.dart';

import '../../domain/entities/financial_calculation.dart';
import '../../domain/validation/calculation_limits.dart';
import '../../domain/validation/solving.dart';
import '../../domain/enum/financial_calculation_target.dart';
import '../../domain/validation/compound_interest_validator.dart';

import 'calculate_financing_verify.dart';
import 'i_calculate_financing.dart';

class CalculateFinancing implements ICalculateFinancing {
  final _verify = const CalculateFinancingVerify();

  @override
  Result<Failure, FinancialCalculation> calculate(FinancialCalculation params) {
    return _verify
        .verifyParameters(params)
        .flatMap(_calculate)
        .flatMap(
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
      FinancialCalculationTarget.finalValue: _calculatePayment,
      FinancialCalculationTarget.interestRate: (params) {
        return _verify.verifyRate(params).flatMap(_calculateRate);
      },
      FinancialCalculationTarget.periods: _CalculateMonths().call,
      FinancialCalculationTarget.initialValue: _calculateInitialValue,
    };

    return detectCompoundInterestTarget(
      params,
    ).flatMap((target) => calculations[target]!(params));
  }

  /// Calcula o valor da Prestação (p):
  /// p = q0 * [ j / (1 - (1 + j)^(-n)) ]
  Result<Failure, FinancialCalculation> _calculatePayment(
    FinancialCalculation params,
  ) {
    final j = params.rate / 100;
    final n = params.periods;
    final q0 = params.initialValue;

    final calc = q0 * (j / (1 - pow(1 + j, -n)));

    return SuccessResult<Failure, FinancialCalculation>(
      params.copyWith(finalValue: calc),
    );
  }

  /// Calcula a Taxa de Juros (j):
  /// p = q0 * [ j / (1 - (1 + j)^(-n)) ]
  Result<Failure, FinancialCalculation> _calculateRate(
    FinancialCalculation params,
  ) {
    final q0 = params.initialValue;
    final n = params.periods;
    final p = params.finalValue;
    final j = solveIncreasing(
      (j) => (q0 * j / (1 - pow(1 + j, -n))) - p,
      0,
      p / q0,
    );

    return SuccessResult<Failure, FinancialCalculation>(
      params.copyWith(rate: j * 100),
    );
  }

  /// Calcula o Valor Financiado (q0):
  /// q0 = [ (1 - (1 + j)^(-n)) / j ] * p
  Result<Failure, FinancialCalculation> _calculateInitialValue(
    FinancialCalculation params,
  ) {
    final j = params.rate / 100;
    final n = params.periods.toDouble();
    final p = params.finalValue;

    final q0 = ((1 - pow(1 + j, -n)) / j) * p;

    return SuccessResult<Failure, FinancialCalculation>(
      params.copyWith(initialValue: q0),
    );
  }
}

/// Calcula a quantidade de Meses (n):
class _CalculateMonths extends CalculateFinancing {
  /// n = -log(1 - (q0 * j) / p) / log(1 + j)
  Result<Failure, FinancialCalculation> call(FinancialCalculation params) {
    return _verify
        .verifyMonths(params)
        .flatMap(_withCalculatedMonths)
        .flatMap(_verify.verifyCalculatedMonths);
  }

  /// Calcula os meses a partir do valor final e devolve os params atualizados.
  Result<Failure, FinancialCalculation> _withCalculatedMonths(
    FinancialCalculation params,
  ) {
    return periodsFromMoney(
      value: params.finalValue,
      periodsFor: (payment) => _monthsFor(params.copyWith(finalValue: payment)),
    ).map((months) => params.copyWith(periods: months));
  }

  double _monthsFor(FinancialCalculation params) {
    final j = params.rate / 100;
    final q0 = params.initialValue;
    final payment = params.finalValue;

    final firstMonthInterest = q0 * j;

    return payment <= firstMonthInterest
        ? double.infinity
        : -log(1 - firstMonthInterest / payment) / log(1 + j);
  }
}
