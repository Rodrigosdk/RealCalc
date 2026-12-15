import 'package:flutter_test/flutter_test.dart';
import 'package:real_calc/modules/metrics/domain/entities/metric.dart';
import 'package:real_calc/shared/cache/model/metric_cache_model.dart';

void main() {
  final metric = Metric(
    anualRate: 14.75,
    variationPercent: -0.25,
    sparklineData: const [15, 14.75],
    sparklineDates: [DateTime(2026, 10, 1), DateTime(2026, 11, 3)],
    lastDate: DateTime(2026, 11, 3),
    updatedAt: DateTime(2026, 11, 3, 10, 30),
    offline: true,
  );

  test('grava as datas em ISO 8601 e não grava o offline', () {
    final json = MetricCacheModel.fromEntity(metric).toJson();

    expect(json, {
      'anualRate': 14.75,
      'variationPercent': -0.25,
      'sparklineData': [15, 14.75],
      'sparklineDates': ['2026-10-01T00:00:00.000', '2026-11-03T00:00:00.000'],
      'lastDate': '2026-11-03T00:00:00.000',
      'updatedAt': '2026-11-03T10:30:00.000',
    });
  });

  test('ida e volta pelo JSON devolve o mesmo Metric, sem o offline', () {
    final json = MetricCacheModel.fromEntity(metric).toJson();
    final read = MetricCacheModel.fromJson(json).toEntity();

    expect(read.anualRate, metric.anualRate);
    expect(read.variationPercent, metric.variationPercent);
    expect(read.sparklineData, metric.sparklineData);
    expect(read.sparklineDates, metric.sparklineDates);
    expect(read.lastDate, metric.lastDate);
    expect(read.updatedAt, metric.updatedAt);
    expect(read.offline, isFalse);
  });

  test('lê números inteiros como double e datas ausentes como null', () {
    final read = MetricCacheModel.fromJson({
      'anualRate': 15,
      'variationPercent': 0,
      'sparklineData': [15, 14],
      'sparklineDates': <String>[],
    }).toEntity();

    expect(read.anualRate, 15.0);
    expect(read.variationPercent, 0.0);
    expect(read.sparklineData, [15.0, 14.0]);
    expect(read.lastDate, isNull);
    expect(read.updatedAt, isNull);
  });
}
