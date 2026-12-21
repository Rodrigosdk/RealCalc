import 'package:flutter_test/flutter_test.dart';
import 'package:real_calc/modules/metrics/domain/entities/selic_point.dart';
import 'package:real_calc/modules/metrics/use_cases/selic/selic_monthly_chart.dart';

void main() {
  const chart = SelicMonthlyChart();

  test('fica com o último ponto de cada mês', () {
    final reduced = chart.reduce([
      SelicPoint(date: DateTime(2026, 9, 1), value: 15),
      SelicPoint(date: DateTime(2026, 9, 30), value: 14.9),
      SelicPoint(date: DateTime(2026, 10, 15), value: 14.8),
      SelicPoint(date: DateTime(2026, 10, 31), value: 14.75),
    ]);

    expect(reduced, [
      SelicPoint(date: DateTime(2026, 9, 30), value: 14.9),
      SelicPoint(date: DateTime(2026, 10, 31), value: 14.75),
    ]);
  });

  test('o mesmo mês de anos diferentes conta separado', () {
    final reduced = chart.reduce([
      SelicPoint(date: DateTime(2025, 10, 31), value: 12),
      SelicPoint(date: DateTime(2026, 10, 31), value: 15),
    ]);

    expect(reduced, hasLength(2));
  });

  test('cinco anos de pontos diários viram os 60 meses mais recentes', () {
    final end = DateTime(2026, 11, 3);
    final daily = [
      for (
        var day = DateTime(2021, 11, 3);
        !day.isAfter(end);
        day = DateTime(day.year, day.month, day.day + 1)
      )
        SelicPoint(date: day, value: 10 + day.month / 100),
    ];

    final reduced = chart.reduce(daily);

    expect(daily.length, greaterThan(1800));
    expect(reduced, hasLength(SelicMonthlyChart.maxPoints));
    expect(reduced.first.date, DateTime(2021, 12, 31));
    expect(reduced.last.date, end);
  });

  test('lista vazia continua vazia', () {
    expect(chart.reduce([]), isEmpty);
  });
}
