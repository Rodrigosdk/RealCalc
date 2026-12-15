import 'dart:convert';

import 'package:real_calc/shared/cache/model/metric_cache_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/metric.dart';
import '../../domain/enum/selic_period.dart';
import '../../domain/repositories/selic/i_selic_cache_repository.dart';

class SelicCacheRepository implements ISelicCacheRepository {
  static String keyFor(SelicPeriod period) {
    return 'selic_cache_${period.name}';
  }

  final Future<SharedPreferences> Function() _preferences;

  SelicCacheRepository([this._preferences = SharedPreferences.getInstance]);

  @override
  Future<Metric?> read(SelicPeriod period) async {
    final raw = (await _preferences()).getString(keyFor(period));

    if (raw == null) return null;

    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;

      return MetricCacheModel.fromJson(json).toEntity();
    } on Object {
      return null;
    }
  }

  @override
  Future<void> save(SelicPeriod period, Metric metric) async {
    await (await _preferences()).setString(
      keyFor(period),
      jsonEncode(MetricCacheModel.fromEntity(metric).toJson()),
    );
  }
}
