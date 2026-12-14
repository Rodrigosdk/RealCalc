import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:real_calc/core/utils/br_number_format.dart';

import '../../../../../core/widgets/types/input_field_state.dart';
import '../../../domain/entities/financial_calculation.dart';
import '../../../domain/enum/financial_calculation_target.dart';
import 'financing_form_state.dart';

/// Estado do formulário das calculadoras financeiras. Os
/// `TextEditingController` ficam na tela, que repassa cada edição para o
/// [changed] e copia para os campos o texto que o estado trouxer.
class FinancingFormCubit extends Cubit<FinancingFormState> {
  FinancingFormCubit() : super(FinancingFormState.initial());

  /// Snapshot atual dos campos, pra mandar pro FinancingCubit calcular.
  FinancialCalculation get financing {
    return state.financing;
  }

  /// A pessoa editou um campo: o destaque de "calculado" deixa de valer.
  /// Texto igual ao do estado (a tela copiando o estado para o campo) não
  /// muda nada.
  void changed(FinancialCalculationTarget field, String text) {
    if (state.textOf(field) == text) return;
    _emit({...state.texts, field: text}, calculatedField: null);
  }

  /// Chamado quando o FinancingCubit termina de calcular com sucesso:
  /// preenche os campos com o resultado e marca o resolvido como
  /// "calculated", num único estado.
  void applyResult(
    FinancialCalculation result,
    FinancialCalculationTarget calculatedField,
  ) {
    _emit({
      FinancialCalculationTarget.initialValue: _decimal(result.initialValue),
      FinancialCalculationTarget.periods: result.periods > 0
          ? result.periods.toString()
          : '',
      FinancialCalculationTarget.interestRate: _decimal(result.rate),
      FinancialCalculationTarget.finalValue: _decimal(result.finalValue),
    }, calculatedField: calculatedField);
  }

  /// Chamado quando o FinancingCubit emite erro: o destaque de "calculado"
  /// não faz mais sentido depois de um erro novo.
  void invalidateCalculatedField() {
    _emit(state.texts, calculatedField: null);
  }

  void clear() {
    _emit(const {}, calculatedField: null);
  }

  String _decimal(double value) {
    return value > 0 ? formatDecimalInput(value) : '';
  }

  void _emit(
    Map<FinancialCalculationTarget, String> texts, {
    required FinancialCalculationTarget? calculatedField,
  }) {
    bool isEmpty(FinancialCalculationTarget field) {
      return (texts[field] ?? '').trim().isEmpty;
    }

    final emptyCount = FinancialCalculationTarget.values.where(isEmpty).length;

    InputFieldState stateFor(FinancialCalculationTarget field) {
      if (!isEmpty(field)) {
        return field == calculatedField
            ? InputFieldState.calculated
            : InputFieldState.neutral;
      }
      return emptyCount == 1
          ? InputFieldState.unknown
          : InputFieldState.neutral;
    }

    emit(
      FinancingFormState(
        calculatedField: calculatedField,
        fieldStates: {
          for (final field in FinancialCalculationTarget.values)
            field: stateFor(field),
        },
        canCalculate: emptyCount == 1,
        texts: Map.unmodifiable(texts),
      ),
    );
  }
}
