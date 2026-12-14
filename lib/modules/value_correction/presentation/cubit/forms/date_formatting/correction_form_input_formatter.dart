import '../../../../domain/enum/correction_index.dart';
import '../../../../domain/enum/date_granularity.dart';
import 'i_correction_form_input_formatter.dart';

class CorrectionFormInputFormatter implements ICorrectionFormInputFormatter {
  @override
  String normalizeDate(String text, CorrectionIndex index) {
    final value = text.trim();
    final parts = value.split('/');
    if (value.isEmpty) return text;

    if (index.granularity == DateGranularity.day) {
      return parts.length == 2 ? '01/$value' : text;
    }
    return parts.length == 3 ? '${parts[1]}/${parts[2]}' : text;
  }

  @override
  String defaultPercentage(CorrectionIndex index) {
    return index == CorrectionIndex.cdi ? '100' : '';
  }
}
