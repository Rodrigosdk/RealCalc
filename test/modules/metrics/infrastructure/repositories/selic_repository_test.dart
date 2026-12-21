import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:real_calc/core/errors/messages.dart';
import 'package:real_calc/core/seed_works/error.dart';
import 'package:real_calc/core/seed_works/result.dart';
import 'package:real_calc/modules/metrics/domain/entities/selic_point.dart';
import 'package:real_calc/modules/metrics/domain/enum/selic_period.dart';
import 'package:real_calc/modules/metrics/infrastructure/repositories/selic_repository.dart';

import '../../../../common_test_utilities/mocks.dart';

void main() {
  late MockNetwork network;
  late SelicRepository repository;

  setUp(() {
    network = MockNetwork();
    repository = SelicRepository(network);
  });

  void networkReturns(List<dynamic> data) {
    when(() => network.get<List<dynamic>>(any())).thenAnswer(
      (_) async => SuccessResult<ErrorMessages, List<dynamic>>(data),
    );
  }

  String formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  String requestedUrl() {
    return verify(
          () => network.get<List<dynamic>>(captureAny()),
        ).captured.single
        as String;
  }

  group('período consultado', () {
    test('12 meses vai de um ano atrás até hoje', () async {
      networkReturns([]);
      final today = DateTime.now();

      await repository.getSeries(SelicPeriod.months12);

      final url = requestedUrl();
      final start = DateTime(today.year - 1, today.month, today.day);
      expect(
        url,
        startsWith('https://api.bcb.gov.br/dados/serie/bcdata.sgs.432'),
      );
      expect(url, contains('dataInicial=${formatDate(start)}'));
      expect(url, contains('dataFinal=${formatDate(today)}'));
    });

    test('5 anos vai de cinco anos atrás até hoje', () async {
      networkReturns([]);
      final today = DateTime.now();

      await repository.getSeries(SelicPeriod.years5);

      final url = requestedUrl();
      final start = DateTime(today.year - 5, today.month, today.day);
      expect(url, contains('dataInicial=${formatDate(start)}'));
      expect(url, contains('dataFinal=${formatDate(today)}'));
    });
  });

  group('conversão dos pontos', () {
    test('converte data e valor do SGS em SelicPoint', () async {
      networkReturns([
        {'data': '30/10/2026', 'valor': '15.00'},
        {'data': '03/11/2026', 'valor': '14.75'},
      ]);

      final result = await repository.getSeries(SelicPeriod.months12);

      expect(result.getOrNull(), [
        SelicPoint(date: DateTime(2026, 10, 30), value: 15),
        SelicPoint(date: DateTime(2026, 11, 3), value: 14.75),
      ]);
    });

    test('aceita valor com vírgula decimal', () async {
      networkReturns([
        {'data': '03/11/2026', 'valor': '14,75'},
      ]);

      final result = await repository.getSeries(SelicPeriod.months12);

      expect(result.getOrNull()!.single.value, 14.75);
    });

    test('ignora pontos sem valor ou com valor inválido', () async {
      networkReturns([
        {'data': '28/10/2026', 'valor': '15.00'},
        {'data': '29/10/2026'},
        {'data': '30/10/2026', 'valor': 'abc'},
        {'data': '31/10/2026', 'valor': ''},
        {'data': '03/11/2026', 'valor': '14.75'},
      ]);

      final result = await repository.getSeries(SelicPeriod.months12);

      expect(result.getOrNull()!.map((point) => point.date), [
        DateTime(2026, 10, 28),
        DateTime(2026, 11, 3),
      ]);
    });

    test('ignora pontos sem data válida e itens que não são objetos', () async {
      networkReturns([
        {'valor': '16.00'},
        {'data': '2026-10-31', 'valor': '15.50'},
        {'data': '31/xx/2026', 'valor': '15.25'},
        'texto',
        {'data': '03/11/2026', 'valor': '14.75'},
      ]);

      final result = await repository.getSeries(SelicPeriod.months12);

      expect(result.getOrNull(), [
        SelicPoint(date: DateTime(2026, 11, 3), value: 14.75),
      ]);
    });

    test('só pontos inválidos devolvem lista vazia', () async {
      networkReturns([
        {'data': '03/11/2026'},
        {'data': '04/11/2026', 'valor': 'n/d'},
      ]);

      final result = await repository.getSeries(SelicPeriod.months12);

      expect(result.getOrNull(), isEmpty);
    });
  });

  test('propaga o erro da rede', () async {
    when(() => network.get<List<dynamic>>(any())).thenAnswer(
      (_) async => FailureResult<ErrorMessages, List<dynamic>>(
        ServerErrorMessages.connectionError,
      ),
    );

    final result = await repository.getSeries(SelicPeriod.months12);

    expect(result.getErrorOrNull(), ServerErrorMessages.connectionError);
  });
}
