import 'package:real_calc/core/errors/failures.dart';
import 'package:real_calc/core/errors/messages.dart';
import 'package:real_calc/core/seed_works/result.dart';
import 'package:real_calc/modules/financial_calculators/domain/entities/financial_calculation.dart';

class CalculateFutureValueVerify {
  const CalculateFutureValueVerify();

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
