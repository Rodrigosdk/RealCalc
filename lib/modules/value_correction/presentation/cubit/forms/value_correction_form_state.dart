import '../../../domain/enum/correction_index.dart';
import '../../../domain/enum/date_granularity.dart';

enum ValueCorrectionField {
  selectedIndex,
  initialDate,
  finalDate,
  percentage,
  value,
}

class ValueCorrectionFormState {
  final CorrectionIndex? index;
  final DateGranularity dateGranularity;
  final bool showsPercentage;
  final bool canCalculate;
  final String warningBannerMessage;
  final Map<ValueCorrectionField, String?> fieldErrors;

  /// Texto de cada campo, como aparece na tela.
  final String initialDate;
  final String finalDate;
  final String percentage;
  final String value;

  const ValueCorrectionFormState({
    required this.index,
    required this.dateGranularity,
    required this.showsPercentage,
    required this.canCalculate,
    required this.warningBannerMessage,
    required this.fieldErrors,
    this.initialDate = '',
    this.finalDate = '',
    this.percentage = '',
    this.value = '',
  });

  factory ValueCorrectionFormState.initial() {
    return const ValueCorrectionFormState(
      index: null,
      dateGranularity: DateGranularity.month,
      showsPercentage: false,
      canCalculate: false,
      warningBannerMessage: '',
      fieldErrors: {
        ValueCorrectionField.selectedIndex: null,
        ValueCorrectionField.initialDate: null,
        ValueCorrectionField.finalDate: null,
        ValueCorrectionField.percentage: null,
        ValueCorrectionField.value: null,
      },
    );
  }

  ValueCorrectionFormState copyWith({
    CorrectionIndex? index,
    DateGranularity? dateGranularity,
    bool? showsPercentage,
    bool? canCalculate,
    String? warningBannerMessage,
    Map<ValueCorrectionField, String?>? fieldErrors,
    String? initialDate,
    String? finalDate,
    String? percentage,
    String? value,
  }) {
    return ValueCorrectionFormState(
      index: index ?? this.index,
      dateGranularity: dateGranularity ?? this.dateGranularity,
      showsPercentage: showsPercentage ?? this.showsPercentage,
      canCalculate: canCalculate ?? this.canCalculate,
      warningBannerMessage: warningBannerMessage ?? this.warningBannerMessage,
      fieldErrors: fieldErrors ?? this.fieldErrors,
      initialDate: initialDate ?? this.initialDate,
      finalDate: finalDate ?? this.finalDate,
      percentage: percentage ?? this.percentage,
      value: value ?? this.value,
    );
  }

  /// Texto do campo. O índice não é um campo de texto.
  String textOf(ValueCorrectionField field) {
    final texts = {
      ValueCorrectionField.initialDate: () => initialDate,
      ValueCorrectionField.finalDate: () => finalDate,
      ValueCorrectionField.percentage: () => percentage,
      ValueCorrectionField.value: () => value,
      ValueCorrectionField.selectedIndex: () =>
          throw UnsupportedError('O índice não é um campo de texto.'),
    };

    return texts[field]!();
  }
}
