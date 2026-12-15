import 'package:real_calc/modules/metrics/domain/entities/metric.dart';

class MetricCacheModel {
  static const String _anualRate = 'anualRate';
  static const String _variationPercent = 'variationPercent';
  static const String _sparklineData = 'sparklineData';
  static const String _sparklineDates = 'sparklineDates';
  static const String _lastDate = 'lastDate';
  static const String _updatedAt = 'updatedAt';

  final double anualRate;
  final double variationPercent;
  final List<double> sparklineData;
  final List<DateTime> sparklineDates;
  final DateTime? lastDate;
  final DateTime? updatedAt;

  const MetricCacheModel({
    required this.anualRate,
    required this.variationPercent,
    required this.sparklineData,
    required this.sparklineDates,
    this.lastDate,
    this.updatedAt,
  });

  factory MetricCacheModel.fromEntity(Metric metric) {
    return MetricCacheModel(
      anualRate: metric.anualRate,
      variationPercent: metric.variationPercent,
      sparklineData: metric.sparklineData,
      sparklineDates: metric.sparklineDates,
      lastDate: metric.lastDate,
      updatedAt: metric.updatedAt,
    );
  }

  factory MetricCacheModel.fromJson(Map<String, dynamic> json) {
    return MetricCacheModel(
      anualRate: (json[_anualRate] as num).toDouble(),
      variationPercent: (json[_variationPercent] as num).toDouble(),
      sparklineData: [
        for (final value in json[_sparklineData] as List)
          (value as num).toDouble(),
      ],
      sparklineDates: [
        for (final value in json[_sparklineDates] as List)
          DateTime.parse(value as String),
      ],
      lastDate: _dateFrom(json[_lastDate]),
      updatedAt: _dateFrom(json[_updatedAt]),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      _anualRate: anualRate,
      _variationPercent: variationPercent,
      _sparklineData: sparklineData,
      _sparklineDates: [
        for (final date in sparklineDates) date.toIso8601String(),
      ],
      _lastDate: lastDate?.toIso8601String(),
      _updatedAt: updatedAt?.toIso8601String(),
    };
  }

  Metric toEntity() {
    return Metric(
      anualRate: anualRate,
      variationPercent: variationPercent,
      sparklineData: sparklineData,
      sparklineDates: sparklineDates,
      lastDate: lastDate,
      updatedAt: updatedAt,
    );
  }

  static DateTime? _dateFrom(Object? value) {
    return value is String ? DateTime.parse(value) : null;
  }
}
