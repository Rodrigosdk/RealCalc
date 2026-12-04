import 'package:flutter_test/flutter_test.dart';
import 'package:real_calc/modules/financial_calculators/domain/entities/financial_calculation.dart';
import 'package:real_calc/modules/financial_calculators/domain/enum/financial_calculation_target.dart';
import 'package:real_calc/core/widgets/types/input_field_state.dart';
import 'package:real_calc/modules/financial_calculators/presentation/cubit/forms/financing_form_cubit.dart';

void main() {
  late FinancingFormCubit cubit;

  setUp(() {
    cubit = FinancingFormCubit();
  });

  tearDown(() async {
    await cubit.close();
  });

  test('remove o estado calculado quando o usuario apaga a taxa', () {
    cubit.applyResult(
      FinancialCalculation(
        initialValue: 5000,
        periods: 12,
        rate: 2,
        finalValue: 500,
      ),
      FinancialCalculationTarget.finalValue,
    );

    expect(cubit.state.calculatedField, FinancialCalculationTarget.finalValue);
    expect(
      cubit.state.stateOf(FinancialCalculationTarget.finalValue),
      InputFieldState.calculated,
    );

    cubit.changed(FinancialCalculationTarget.interestRate, '');

    expect(cubit.state.calculatedField, isNull);
    expect(
      cubit.state.stateOf(FinancialCalculationTarget.finalValue),
      InputFieldState.neutral,
    );
    expect(
      cubit.state.stateOf(FinancialCalculationTarget.interestRate),
      InputFieldState.unknown,
    );
  });

  test('escreve a taxa calculada com duas casas', () {
    cubit.applyResult(
      FinancialCalculation(
        initialValue: 2500,
        periods: 12,
        rate: 2.0000694603100793,
        finalValue: 236.40,
      ),
      FinancialCalculationTarget.interestRate,
    );

    expect(cubit.state.textOf(FinancialCalculationTarget.interestRate), '2,00');
    expect(cubit.financing.rate, 2);
  });

  test('texto igual ao do estado não apaga o destaque do calculado', () {
    cubit.applyResult(
      FinancialCalculation(
        initialValue: 2500,
        periods: 12,
        rate: 2,
        finalValue: 236.40,
      ),
      FinancialCalculationTarget.finalValue,
    );

    cubit.changed(FinancialCalculationTarget.finalValue, '236,40');

    expect(cubit.state.calculatedField, FinancialCalculationTarget.finalValue);
  });

  test('guarda o texto de cada campo e libera o cálculo com um vazio', () {
    cubit
      ..changed(FinancialCalculationTarget.initialValue, '2.500,00')
      ..changed(FinancialCalculationTarget.periods, '12')
      ..changed(FinancialCalculationTarget.interestRate, '2,00');

    expect(cubit.state.canCalculate, isTrue);
    expect(cubit.state.emptyFields, {FinancialCalculationTarget.finalValue});
    expect(
      cubit.state.stateOf(FinancialCalculationTarget.finalValue),
      InputFieldState.unknown,
    );
    expect(cubit.financing.initialValue, 2500);
    expect(cubit.financing.periods, 12);
  });

  test('clear apaga os textos e o destaque', () {
    cubit.applyResult(
      FinancialCalculation(
        initialValue: 2500,
        periods: 12,
        rate: 2,
        finalValue: 236.40,
      ),
      FinancialCalculationTarget.finalValue,
    );

    cubit.clear();

    expect(cubit.state.emptyFields, FinancialCalculationTarget.values.toSet());
    expect(cubit.state.calculatedField, isNull);
    expect(cubit.state.canCalculate, isFalse);
  });
}
