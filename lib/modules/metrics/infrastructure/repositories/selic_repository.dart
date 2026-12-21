import 'package:real_calc/core/seed_works/error.dart';
import 'package:real_calc/core/seed_works/network.dart';
import 'package:real_calc/core/seed_works/result.dart';
import 'package:real_calc/modules/metrics/domain/entities/selic_point.dart';
import 'package:real_calc/modules/metrics/domain/enum/selic_period.dart';
import 'package:real_calc/modules/metrics/domain/repositories/selic/i_selic_network_only_repository.dart';
import 'package:real_calc/shared/network/response/sgs_point_response.dart';

class SelicRepository implements ISelicNetworkOnlyRepository {
  final String _endpoint = 'https://api.bcb.gov.br/dados/serie/bcdata.sgs.432';
  final Network _network;

  SelicRepository(this._network);

  @override
  Future<Result<ErrorMessages, List<SelicPoint>>> getSeries(
    SelicPeriod period,
  ) async {
    final end = DateTime.now();
    final start = DateTime(end.year, end.month - period.months, end.day);

    final response = await _network.get<List<dynamic>>(
      '$_endpoint/dados?formato=json'
      '&dataInicial=${_formatDate(start)}&dataFinal=${_formatDate(end)}',
    );

    return response.map(_toPoints);
  }

  /// Ignora os pontos sem data ou valor válidos.
  List<SelicPoint> _toPoints(List<dynamic> data) {
    final points = <SelicPoint>[];

    for (final item in data.whereType<Map<String, dynamic>>()) {
      final response = SgsPointResponse.fromJson(item);
      final date = _parseDate(response.data);
      final value = _parseValue(response.valor);

      if (date != null && value != null) {
        points.add(SelicPoint(date: date, value: value));
      }
    }

    return points;
  }

  double? _parseValue(String? value) {
    final parsed = double.tryParse(value?.trim().replaceAll(',', '.') ?? '');

    if (parsed == null || !parsed.isFinite) {
      return null;
    }

    return parsed;
  }

  DateTime? _parseDate(String? value) {
    final parts = value?.split('/').map(int.tryParse).toList();

    if (parts == null || parts.length != 3 || parts.contains(null)) {
      return null;
    }

    return DateTime(parts[2]!, parts[1]!, parts[0]!);
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }
}
