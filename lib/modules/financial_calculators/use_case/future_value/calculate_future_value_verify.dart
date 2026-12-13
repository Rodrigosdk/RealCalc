import 'package:real_calc/core/errors/failures.dart';
import 'package:real_calc/core/errors/messages.dart';
import 'package:real_calc/core/seed_works/result.dart';
import 'package:real_calc/modules/financial_calculators/domain/entities/financial_calculation.dart';

/// Verificações do valor futuro. Devolvem o próprio valor recebido quando
/// ele é válido.
class CalculateFutureValueVerify {
  const CalculateFutureValueVerify();

  /// Só há taxa positiva se o valor final passa do inicial.
  Result<Failure, FinancialCalculation> verifyRate(
    FinancialCalculation params,
  ) {
    if (params.finalValue <= params.initialValue) {
      return FailureResult<Failure, FinancialCalculation>(
        const ValidationFailure(
          message: [FutureValueValidationMessage.finalNotAboveInitial],
        ),
      );
    }

    return SuccessResult<Failure, FinancialCalculation>(params);
  }

  /// Prazo já calculado menor que um período: o valor final não passa do
  /// inicial o bastante.
  Result<Failure, FinancialCalculation> verifyCalculatedPeriods(
    FinancialCalculation result,
  ) {
    if (result.periods < 1) {
      return FailureResult<Failure, FinancialCalculation>(
        const ValidationFailure(
          message: [FutureValueValidationMessage.finalNotAboveInitial],
        ),
      );
    }

    return SuccessResult<Failure, FinancialCalculation>(result);
  }
}
