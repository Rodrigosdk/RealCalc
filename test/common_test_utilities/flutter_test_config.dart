import 'dart:async';

import 'package:mocktail/mocktail.dart';
import 'package:real_calc/modules/financial_calculators/domain/enum/financial_calculation_target.dart';
import 'package:real_calc/modules/value_correction/domain/enum/correction_index.dart';
import 'package:real_calc/modules/value_correction/domain/enum/series_kind.dart';

import 'entities/value_correction_builder.dart';
import 'fake_financing.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  registerFallbackValue(FinancialCalculationTarget.initialValue);
  registerFallbackValue(FakeFinancing());
  registerFallbackValue(FakeFinancialCalculation());
  registerFallbackValue(CorrectionIndex.ipca);
  registerFallbackValue(SeriesKind.monthlyVariation);
  registerFallbackValue(ValueCorrectionBuilder.build());

  await testMain();
}
