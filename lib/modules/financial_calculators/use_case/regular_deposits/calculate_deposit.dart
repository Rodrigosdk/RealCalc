import 'dart:math';

import 'package:real_calc/core/errors/failures.dart';
import 'package:real_calc/core/seed_works/result.dart';
import 'package:real_calc/modules/financial_calculators/domain/validation/compound_interest_validator.dart';

import '../../domain/entities/financial_calculation.dart';
import '../../domain/validation/calculation_limits.dart';
import '../../domain/validation/solving.dart';
import '../../domain/enum/financial_calculation_target.dart';
import 'calculate_deposit_verify.dart';
import 'i_calculate_deposit.dart';

class CalculateDeposit implements ICalculateDeposit {
  final _verify = const CalculateDepositVerify();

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
      FinancialCalculationTarget.interestRate: _calculateInterestRate,
      FinancialCalculationTarget.periods: _calculateNumberOfPeriods,
      FinancialCalculationTarget.initialValue: _calculateDepositAmount,
    };

    return detectCompoundInterestTarget(
      params,
    ).flatMap((target) => calculations[target]!(params));
  }

  Result<Failure, FinancialCalculation> _calculateFinalValue(
    FinancialCalculation params,
  ) {
    final rate = params.rate / 100;

    if (rate == 0) {
      final calc = params.initialValue * params.periods;

      return SuccessResult<Failure, FinancialCalculation>(
        params.copyWith(finalValue: calc),
      );
    }

    final calc =
        params.initialValue *
        ((pow(1 + rate, params.periods) - 1) / rate) *
        (1 + rate);

    return SuccessResult<Failure, FinancialCalculation>(
      params.copyWith(finalValue: calc.toDouble()),
    );
  }

  Result<Failure, FinancialCalculation> _calculateDepositAmount(
    FinancialCalculation params,
  ) {
    final rate = params.rate / 100;

    if (rate == 0) {
      final calc = params.finalValue / params.periods;

      return SuccessResult<Failure, FinancialCalculation>(
        params.copyWith(initialValue: calc),
      );
    }

    final calc =
        params.finalValue /
        (((pow(1 + rate, params.periods) - 1) / rate) * (1 + rate));

    return SuccessResult<Failure, FinancialCalculation>(
      params.copyWith(initialValue: calc.toDouble()),
    );
  }

  Result<Failure, FinancialCalculation> _calculateNumberOfPeriods(
    FinancialCalculation params,
  ) {
    final rate = params.rate / 100;
    final deposit = params.initialValue;

    if (rate == 0) {
      return SuccessResult<Failure, FinancialCalculation>(
        params.copyWith(periods: (params.finalValue / deposit).round()),
      );
    }

    double periodsFor(double value) {
      return log(value * rate / (deposit * (1 + rate)) + 1) / log(1 + rate);
    }

    return periodsFromMoney(
      value: params.finalValue,
      periodsFor: periodsFor,
    ).flatMap(
      (periods) =>
          _verify.verifyCalculatedPeriods(params.copyWith(periods: periods)),
    );
  }

  Result<Failure, FinancialCalculation> _calculateInterestRate(
    FinancialCalculation params,
  ) {
    return _verify.verifyRate(params).flatMap((params) {
      final deposit = params.initialValue;
      final periods = params.periods;
      final finalValue = params.finalValue;

      double finalValueFor(double rate) {
        return deposit * ((pow(1 + rate, periods) - 1) / rate) * (1 + rate);
      }

      // O valor final é sempre maior que deposit * (1 + rate)^periods, então a
      // taxa fica abaixo da que faz só esse termo chegar ao valor final.
      final upper = pow(finalValue / deposit, 1 / periods) - 1;
      final rate = solveIncreasing(
        (rate) => finalValueFor(rate) - finalValue,
        0,
        upper.toDouble(),
      );

      return SuccessResult<Failure, FinancialCalculation>(
        params.copyWith(rate: rate * 100),
      );
    });
  }
}
