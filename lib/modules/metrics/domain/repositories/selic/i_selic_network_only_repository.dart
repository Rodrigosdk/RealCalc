import 'package:real_calc/core/seed_works/error.dart';
import 'package:real_calc/core/seed_works/result.dart';
import 'package:real_calc/modules/metrics/domain/entities/selic_point.dart';
import 'package:real_calc/modules/metrics/domain/enum/selic_period.dart';

abstract class ISelicNetworkOnlyRepository {
  Future<Result<ErrorMessages, List<SelicPoint>>> getSeries(SelicPeriod period);
}
