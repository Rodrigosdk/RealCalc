import 'package:real_calc/modules/value_correction/domain/entities/series_point.dart';

abstract final class SeriesPointBuilder {
  /// Um ponto por mês, no dia 1, a partir do mês de [start].
  static List<SeriesPoint> buildMonthly(DateTime start, List<double> values) {
    return [
      for (final (i, value) in values.indexed)
        SeriesPoint(date: DateTime(start.year, start.month + i), value: value),
    ];
  }

  /// Um ponto por dia, a partir de [start].
  static List<SeriesPoint> buildDaily(DateTime start, List<double> values) {
    return [
      for (final (i, value) in values.indexed)
        SeriesPoint(
          date: DateTime(start.year, start.month, start.day + i),
          value: value,
        ),
    ];
  }
}
