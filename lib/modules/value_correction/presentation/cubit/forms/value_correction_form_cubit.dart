import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/enum/correction_index.dart';
import '../../../domain/enum/date_granularity.dart';
import 'date_formatting/i_correction_form_input_formatter.dart';
import 'validation/i_correction_form_validator.dart';
import 'value_correction_form_state.dart';

/// Estado do formulário da Correção. Os `TextEditingController` ficam na
/// tela, que repassa cada edição para o [changed] e copia para os campos o
/// texto que o estado trouxer.
class ValueCorrectionFormCubit extends Cubit<ValueCorrectionFormState> {
  final ICorrectionFormInputFormatter _inputFormatter;
  final ICorrectionFormValidator _validator;

  /// Data editada por último, para a mensagem de ordem inválida aparecer no
  /// campo que a pessoa acabou de mexer.
  ValueCorrectionField? _lastEditedDateField;

  ValueCorrectionFormCubit(this._inputFormatter, this._validator)
    : super(ValueCorrectionFormState.initial()) {
    _refreshValidation();
  }

  /// A pessoa editou um campo de texto. Texto igual ao do estado (a tela
  /// copiando o estado para o campo) não muda nada.
  void changed(ValueCorrectionField field, String text) {
    if (state.textOf(field) == text) return;

    if (field == ValueCorrectionField.initialDate ||
        field == ValueCorrectionField.finalDate) {
      _lastEditedDateField = field;
    }
    emit(
      state.copyWith(
        initialDate: field == ValueCorrectionField.initialDate ? text : null,
        finalDate: field == ValueCorrectionField.finalDate ? text : null,
        percentage: field == ValueCorrectionField.percentage ? text : null,
        value: field == ValueCorrectionField.value ? text : null,
      ),
    );
    _refreshValidation();
  }

  void _refreshValidation() {
    final validation = _validator.validate(
      index: state.index,
      initialDate: state.initialDate,
      finalDate: state.finalDate,
      percentage: state.percentage,
      lastEditedDateField: _lastEditedDateField,
    );
    final index = state.index;

    emit(
      state.copyWith(
        index: index,
        dateGranularity: index?.granularity ?? DateGranularity.month,
        showsPercentage: index == CorrectionIndex.cdi,
        canCalculate: validation.canCalculate,
        warningBannerMessage: validation.warningBannerMessage,
        fieldErrors: validation.fieldErrors,
      ),
    );
  }

  void setIndex(CorrectionIndex newIndex) {
    _lastEditedDateField = null;

    emit(
      state.copyWith(
        index: newIndex,
        dateGranularity: newIndex.granularity,
        showsPercentage: newIndex == CorrectionIndex.cdi,
        canCalculate: false,
        initialDate: _inputFormatter.normalizeDate(state.initialDate, newIndex),
        finalDate: _inputFormatter.normalizeDate(state.finalDate, newIndex),
        percentage: _inputFormatter.defaultPercentage(newIndex),
      ),
    );
    _refreshValidation();
  }

  void clear() {
    _lastEditedDateField = null;
    emit(ValueCorrectionFormState.initial());
  }
}
