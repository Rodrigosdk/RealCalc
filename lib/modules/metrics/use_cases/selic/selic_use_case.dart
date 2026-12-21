import 'package:real_calc/core/errors/messages.dart';
import 'package:real_calc/core/seed_works/error.dart';
import 'package:real_calc/core/seed_works/result.dart';
import 'package:real_calc/modules/metrics/domain/entities/metric.dart';
import 'package:real_calc/modules/metrics/domain/entities/selic_point.dart';
import 'package:real_calc/modules/metrics/domain/enum/selic_period.dart';
import 'package:real_calc/modules/metrics/domain/repositories/selic/i_selic_cache_repository.dart';
import 'package:real_calc/modules/metrics/domain/repositories/selic/i_selic_network_only_repository.dart';

import 'i_selic_use_case.dart';
import 'selic_monthly_chart.dart';
import 'selic_variation.dart';

class SelicUseCase implements ISelicUseCase {
  final ISelicNetworkOnlyRepository _network;
  final ISelicCacheRepository _cache;
  final _variation = const SelicVariation();
  final _monthlyChart = const SelicMonthlyChart();

  SelicUseCase(this._network, this._cache);

  @override
  Future<Result<ErrorMessages, Metric>> getSelic(SelicPeriod period) async {
    final series = await _network.getSeries(period);
    final metric = series.flatMap((points) => _toMetric(period, points));

    return metric.fold(
      (error) => _fromCache(period, error),
      (metric) => _saveInCache(period, metric),
    );
  }

  Result<ErrorMessages, Metric> _toMetric(
    SelicPeriod period,
    List<SelicPoint> points,
  ) {
    if (points.isEmpty) {
      return FailureResult<ErrorMessages, Metric>(
        ServerErrorMessages.invalidResponse,
      );
    }

    final chart = period == SelicPeriod.years5
        ? _monthlyChart.reduce(points)
        : points;

    return SuccessResult<ErrorMessages, Metric>(
      Metric(
        anualRate: points.last.value,
        variationPercent: _variation.calculate(points),
        sparklineData: [for (final point in chart) point.value],
        sparklineDates: [for (final point in chart) point.date],
        lastDate: points.last.date,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<Result<ErrorMessages, Metric>> _fromCache(
    SelicPeriod period,
    ErrorMessages error,
  ) async {
    final cached = await _cache.read(period);

    if (cached == null) {
      return FailureResult<ErrorMessages, Metric>(error);
    }

    return SuccessResult<ErrorMessages, Metric>(cached.copyWith(offline: true));
  }

  Future<Result<ErrorMessages, Metric>> _saveInCache(
    SelicPeriod period,
    Metric metric,
  ) async {
    try {
      await _cache.save(period, metric);
    } on Object {
      // Sem cache o app só perde o modo offline; o valor da rede segue.
    }

    return SuccessResult<ErrorMessages, Metric>(metric);
  }
}
