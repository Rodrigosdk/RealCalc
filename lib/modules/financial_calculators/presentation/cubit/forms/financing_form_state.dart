import '../../../../../core/widgets/types/input_field_state.dart';
import '../../../domain/entities/financial_calculation.dart';
import '../../../domain/enum/financial_calculation_target.dart';

class FinancingFormState {
  final FinancialCalculationTarget? calculatedField;
  final Map<FinancialCalculationTarget, InputFieldState> fieldStates;
  final bool canCalculate;

  /// Texto de cada campo, como aparece na tela ("2.500,00").
  final Map<FinancialCalculationTarget, String> texts;

  const FinancingFormState({
    required this.calculatedField,
    required this.fieldStates,
    required this.canCalculate,
    this.texts = const {},
  });

  factory FinancingFormState.initial() {
    return const FinancingFormState(
      calculatedField: null,
      fieldStates: {
        FinancialCalculationTarget.initialValue: InputFieldState.neutral,
        FinancialCalculationTarget.periods: InputFieldState.neutral,
        FinancialCalculationTarget.interestRate: InputFieldState.neutral,
        FinancialCalculationTarget.finalValue: InputFieldState.neutral,
      },
      canCalculate: false,
    );
  }

  InputFieldState stateOf(FinancialCalculationTarget field) {
    return fieldStates[field] ?? InputFieldState.neutral;
  }

  String textOf(FinancialCalculationTarget field) {
    return texts[field] ?? '';
  }

  bool isEmpty(FinancialCalculationTarget field) {
    return textOf(field).trim().isEmpty;
  }

  Set<FinancialCalculationTarget> get emptyFields {
    return {
      for (final field in FinancialCalculationTarget.values)
        if (isEmpty(field)) field,
    };
  }

  /// Snapshot dos campos, pra mandar pro cubit de cálculo.
  FinancialCalculation get financing {
    return FinancialCalculation(
      initialValue: _parseDecimal(
        textOf(FinancialCalculationTarget.initialValue),
      ),
      periods: int.tryParse(textOf(FinancialCalculationTarget.periods)) ?? 0,
      rate: _parseDecimal(textOf(FinancialCalculationTarget.interestRate)),
      finalValue: _parseDecimal(textOf(FinancialCalculationTarget.finalValue)),
    );
  }

  static double _parseDecimal(String text) {
    final cleaned = text.replaceAll('.', '').replaceAll(',', '.');
    return double.tryParse(cleaned) ?? 0;
  }
}
