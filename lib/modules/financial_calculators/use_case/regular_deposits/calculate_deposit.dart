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
      FinancialCalculationTarget.interestRate: (FinancialCalculation params) {
        return _verify.verifyRate(params).flatMap(_calculateInterestRate);
      },
      FinancialCalculationTarget.periods: _CalculatePeriods().execute,
      FinancialCalculationTarget.initialValue: _calculateDepositAmount,
    };

    return detectCompoundInterestTarget(
      params,
    ).flatMap((target) => calculations[target]!(params));
  }

  /// Calcula o Valor Final (VF):
  /// VF = D * (1 + i) * [ ((1 + i)^n - 1) / i ]
  Result<Failure, FinancialCalculation> _calculateFinalValue(
    FinancialCalculation params,
  ) {
    final d = params.initialValue;
    final i = params.rate / 100;
    final n = params.periods;

    if (i == 0) {
      return SuccessResult<Failure, FinancialCalculation>(
        params.copyWith(finalValue: d * n),
      );
    }

    final vf = d * ((pow(1 + i, n) - 1) / i) * (1 + i);

    return SuccessResult<Failure, FinancialCalculation>(
      params.copyWith(finalValue: vf),
    );
  }

  /// Calcula o valor do Depósito (D):
  /// D = VF / [ (1 + i) * ((1 + i)^n - 1) / i ]
  Result<Failure, FinancialCalculation> _calculateDepositAmount(
    FinancialCalculation params,
  ) {
    final vf = params.finalValue;
    final i = params.rate / 100;
    final n = params.periods;

    if (i == 0) {
      return SuccessResult<Failure, FinancialCalculation>(
        params.copyWith(initialValue: vf / n),
      );
    }

    final d = vf / (((pow(1 + i, n) - 1) / i) * (1 + i));

    return SuccessResult<Failure, FinancialCalculation>(
      params.copyWith(initialValue: d),
    );
  }

  /// Calcula a Taxa de Juros (i):
  /// VF = D * (1 + i) * [ ((1 + i)^n - 1) / i ]
  Result<Failure, FinancialCalculation> _calculateInterestRate(
    FinancialCalculation params,
  ) {
    final d = params.initialValue;
    final n = params.periods;
    final vf = params.finalValue;

    // O valor final é sempre maior que d * (1 + i)^n, então a taxa fica abaixo
    // da que faz só esse termo chegar ao valor final.
    final upper = pow(vf / d, 1 / n).toDouble() - 1;
    final i = solveIncreasing(
      (i) => (d * ((pow(1 + i, n) - 1) / i) * (1 + i)) - vf,
      0,
      upper,
    );

    return SuccessResult<Failure, FinancialCalculation>(
      params.copyWith(rate: i * 100),
    );
  }
}

/// Calcula a quantidade de Meses (n):
class _CalculatePeriods extends CalculateDeposit {
  /// n = log(VF * i / (D * (1 + i)) + 1) / log(1 + i)
  Result<Failure, FinancialCalculation> execute(FinancialCalculation params) {
    if (params.rate == 0) {
      final n = (params.finalValue / params.initialValue).round();

      return SuccessResult<Failure, FinancialCalculation>(
        params.copyWith(periods: n),
      );
    }

    return _withCalculatedPeriods(
      params,
    ).flatMap(_verify.verifyCalculatedPeriods);
  }

  Result<Failure, FinancialCalculation> _withCalculatedPeriods(
    FinancialCalculation params,
  ) {
    return periodsFromMoney(
      value: params.finalValue,
      periodsFor: (value) => _periodsFor(params.copyWith(finalValue: value)),
    ).map((periods) => params.copyWith(periods: periods));
  }

  double _periodsFor(FinancialCalculation params) {
    final d = params.initialValue;
    final i = params.rate / 100;
    final vf = params.finalValue;

    return log(vf * i / (d * (1 + i)) + 1) / log(1 + i);
  }
}
