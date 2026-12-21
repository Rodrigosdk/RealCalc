import 'package:real_calc/modules/metrics/domain/entities/selic_point.dart';

class SelicVariation {
  const SelicVariation();

  /// Diferença, em pontos percentuais, entre a taxa atual e a última taxa
  /// diferente dela, com duas casas decimais.
  double calculate(List<SelicPoint> points) {
    if (points.isEmpty) {
      return 0;
    }

    final current = points.last.value;
    final previous = points.reversed
        .map((point) => point.value)
        .firstWhere((value) => value != current, orElse: () => current);

    return ((current - previous) * 100).round() / 100;
  }
}
