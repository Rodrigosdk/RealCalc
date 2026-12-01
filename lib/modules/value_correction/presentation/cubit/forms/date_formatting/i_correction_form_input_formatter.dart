import '../../../../domain/enum/correction_index.dart';

abstract interface class ICorrectionFormInputFormatter {
  /// A data no formato do índice: "dd/MM/yyyy" para os diários e "MM/yyyy"
  /// para os mensais. Texto que não parece data volta como veio.
  String normalizeDate(String text, CorrectionIndex index);

  /// Percentual que o campo recebe ao escolher o índice: "100" no CDI e
  /// vazio nos outros.
  String defaultPercentage(CorrectionIndex index);
}
