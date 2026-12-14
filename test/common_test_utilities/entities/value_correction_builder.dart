import 'package:real_calc/modules/value_correction/domain/entities/period.dart';
import 'package:real_calc/modules/value_correction/domain/entities/value_correction.dart';
import 'package:real_calc/modules/value_correction/domain/enum/correction_index.dart';

abstract final class ValueCorrectionBuilder {
  /// Correção válida pelo IPCA; o teste informa só o que importa.
  ///
  /// Sem [adjustedValue], o valor corrigido é igual ao original.
  static ValueCorrection build({
    CorrectionIndex index = CorrectionIndex.ipca,
    DateTime? initial,
    DateTime? end,
    double percentage = 100,
    double? originalValue = 1000,
    double factor = 1,
    double? adjustedValue,
    double variation = 0,
  }) {
    return ValueCorrection(
      index: index.sgsCode,
      period: Period(
        initial: initial ?? DateTime(2024, 1, 1),
        end: end ?? DateTime(2024, 2, 1),
      ),
      percentage: percentage,
      originalValue: originalValue,
      factor: factor,
      adjustedValue: adjustedValue ?? originalValue,
      variation: variation,
    );
  }

  /// R$ 5.555,55 pelo IPCA de 12/2001 a 12/2003, já corrigido.
  static ValueCorrection buildIpcaResult({bool withValue = true}) {
    return build(
      initial: DateTime(2001, 12),
      end: DateTime(2003, 12),
      originalValue: withValue ? 5555.55 : null,
      factor: 1.2379507,
      adjustedValue: withValue ? 6877.498 : null,
      variation: 23.79507,
    );
  }
}
