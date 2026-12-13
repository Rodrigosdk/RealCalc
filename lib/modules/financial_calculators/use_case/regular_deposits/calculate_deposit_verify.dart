import 'package:real_calc/core/errors/failures.dart';
import 'package:real_calc/core/errors/messages.dart';
import 'package:real_calc/core/seed_works/result.dart';
import 'package:real_calc/modules/financial_calculators/domain/entities/financial_calculation.dart';

/// Verificações dos depósitos regulares. Devolvem o próprio valor recebido quando
/// ele é válido.
class CalculateDepositVerify {
  const CalculateDepositVerify();

  /// Só há taxa positiva se o valor final passa da soma dos depósitos.
  Result<Failure, FinancialCalculation> verifyRate(
    FinancialCalculation params,
  ) {
    if (params.finalValue <= params.initialValue * params.periods) {
      return FailureResult<Failure, FinancialCalculation>(
        const ValidationFailure(
          message: [RegularDepositsValidationMessage.noPositiveRate],
        ),
      );
    }

    return SuccessResult<Failure, FinancialCalculation>(params);
  }

  /// Prazo já calculado menor que um mês: o valor final não chega ao do
  /// primeiro mês.
  Result<Failure, FinancialCalculation> verifyCalculatedPeriods(
    FinancialCalculation result,
  ) {
    if (result.periods < 1) {
      return FailureResult<Failure, FinancialCalculation>(
        const ValidationFailure(
          message: [RegularDepositsValidationMessage.finalBelowFirstMonth],
        ),
      );
    }

    return SuccessResult<Failure, FinancialCalculation>(result);
  }
}
