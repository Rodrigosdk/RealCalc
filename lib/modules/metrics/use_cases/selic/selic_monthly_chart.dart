import 'dart:math';

import 'package:real_calc/modules/metrics/domain/entities/selic_point.dart';

class SelicMonthlyChart {
  static const maxPoints = 60;

  const SelicMonthlyChart();

  /// Fica com o último ponto de cada mês, nos [maxPoints] meses mais recentes.
  List<SelicPoint> reduce(List<SelicPoint> points) {
    final lastOfMonth = <int, SelicPoint>{};

    for (final point in points) {
      lastOfMonth[point.date.year * 12 + point.date.month] = point;
    }

    final monthly = lastOfMonth.values.toList();

    return monthly.skip(max(0, monthly.length - maxPoints)).toList();
  }
}
