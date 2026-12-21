import 'package:real_calc/core/seed_works/error.dart';
import 'package:real_calc/core/seed_works/result.dart';
import 'package:real_calc/modules/metrics/domain/entities/metric.dart';
import 'package:real_calc/modules/metrics/domain/enum/selic_period.dart';

abstract class ISelicUseCase {
  Future<Result<ErrorMessages, Metric>> getSelic(SelicPeriod period);
}
