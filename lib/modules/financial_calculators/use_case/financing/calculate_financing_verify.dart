import 'package:real_calc/core/errors/failures.dart';
import 'package:real_calc/core/errors/messages.dart';
import 'package:real_calc/core/seed_works/result.dart';
import 'package:real_calc/modules/financial_calculators/domain/entities/financial_calculation.dart';
import 'package:real_calc/modules/financial_calculators/domain/validation/solving.dart';

/// Verificações do financiamento. Devolvem o próprio valor recebido quando ele
/// é válido.
class CalculateFinancingVerify {
  const CalculateFinancingVerify();

  /// Valor financiado e taxa não podem estar vazios ao mesmo tempo.
  Result<Failure, FinancialCalculation> verifyParameters(
    FinancialCalculation params,
  ) {
    if (params.initialValue <= 0 && params.rate <= 0) {
      return FailureResult<Failure, FinancialCalculation>(
        const ValidationFailure(
          message: [
            FinancialCalculationValidationMessage.invalidParameterCount,
          ],
        ),
      );
    }

    return SuccessResult<Failure, FinancialCalculation>(params);
  }

  /// Só há taxa positiva se as prestações somam mais que o valor financiado.
  Result<Failure, FinancialCalculation> verifyRate(
    FinancialCalculation params,
  ) {
    if (params.finalValue * params.periods <= params.initialValue) {
      return FailureResult<Failure, FinancialCalculation>(
        const ValidationFailure(
          message: [FinancingValidationMessage.noPositiveRate],
        ),
      );
    }

    return SuccessResult<Failure, FinancialCalculation>(params);
  }

  /// A dívida só é quitada se a prestação cobre os juros do primeiro mês.
  Result<Failure, FinancialCalculation> verifyMonths(
    FinancialCalculation params,
  ) {
    final firstMonthInterest = params.initialValue * (params.rate / 100);

    if (params.finalValue + halfCent <= firstMonthInterest) {
      return FailureResult<Failure, FinancialCalculation>(
        ValidationFailure(
          message: [PaymentBelowInterestError(firstMonthInterest)],
        ),
      );
    }

    return SuccessResult<Failure, FinancialCalculation>(params);
  }

  /// Prazo já calculado menor que um mês: a prestação passa da dívida com os
  /// juros.
  Result<Failure, FinancialCalculation> verifyCalculatedMonths(
    FinancialCalculation result,
  ) {
    if (result.periods < 1) {
      return FailureResult<Failure, FinancialCalculation>(
        const ValidationFailure(
          message: [FinancingValidationMessage.paymentAboveDebt],
        ),
      );
    }

    return SuccessResult<Failure, FinancialCalculation>(result);
  }
}
