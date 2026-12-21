import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:real_calc/core/errors/messages.dart';
import 'package:real_calc/core/seed_works/error.dart';
import 'package:real_calc/core/seed_works/result.dart';
import 'package:real_calc/modules/metrics/domain/entities/metric.dart';
import 'package:real_calc/modules/metrics/domain/entities/selic_point.dart';
import 'package:real_calc/modules/metrics/domain/enum/selic_period.dart';
import 'package:real_calc/modules/metrics/domain/repositories/selic/i_selic_cache_repository.dart';
import 'package:real_calc/modules/metrics/domain/repositories/selic/i_selic_network_only_repository.dart';
import 'package:real_calc/modules/metrics/use_cases/selic/selic_monthly_chart.dart';
import 'package:real_calc/modules/metrics/use_cases/selic/selic_use_case.dart';

class MockSelicRepository extends Mock implements ISelicNetworkOnlyRepository {}

class MockSelicCache extends Mock implements ISelicCacheRepository {}

void main() {
  late MockSelicRepository repository;
  late MockSelicCache cache;
  late SelicUseCase useCase;

  setUpAll(() {
    registerFallbackValue(SelicPeriod.months12);
    registerFallbackValue(
      Metric(anualRate: 0, variationPercent: 0, sparklineData: const []),
    );
  });

  setUp(() {
    repository = MockSelicRepository();
    cache = MockSelicCache();
    when(() => cache.save(any(), any())).thenAnswer((_) async {});
    when(() => cache.read(any())).thenAnswer((_) async => null);
    useCase = SelicUseCase(repository, cache);
  });

  Metric cached() {
    return Metric(
      anualRate: 15,
      variationPercent: 0,
      sparklineData: const [15, 15],
      updatedAt: DateTime(2026, 10, 21),
    );
  }

  void networkReturns(List<SelicPoint> points) {
    when(() => repository.getSeries(any())).thenAnswer(
      (_) async => SuccessResult<ErrorMessages, List<SelicPoint>>(points),
    );
  }

  void networkFails() {
    when(() => repository.getSeries(any())).thenAnswer(
      (_) async => FailureResult<ErrorMessages, List<SelicPoint>>(
        ServerErrorMessages.connectionError,
      ),
    );
  }

  group('rede ok', () {
    test('monta o Metric com a taxa, a variação e os pontos', () async {
      networkReturns([
        SelicPoint(date: DateTime(2026, 10, 30), value: 15),
        SelicPoint(date: DateTime(2026, 11, 3), value: 14.75),
      ]);

      final metric = (await useCase.getSelic(
        SelicPeriod.months12,
      )).getOrNull()!;

      expect(metric.anualRate, 14.75);
      expect(metric.variationPercent, -0.25);
      expect(metric.sparklineData, [15.0, 14.75]);
      expect(metric.sparklineDates, [
        DateTime(2026, 10, 30),
        DateTime(2026, 11, 3),
      ]);
      expect(metric.lastDate, DateTime(2026, 11, 3));
      expect(metric.offline, isFalse);
      verify(() => repository.getSeries(SelicPeriod.months12)).called(1);
    });

    test('grava no cache do período com a data de atualização', () async {
      networkReturns([SelicPoint(date: DateTime(2026, 11, 3), value: 14.75)]);
      final before = DateTime.now();

      final metric = (await useCase.getSelic(
        SelicPeriod.months12,
      )).getOrNull()!;

      final after = DateTime.now();
      final saved =
          verify(
                () => cache.save(SelicPeriod.months12, captureAny()),
              ).captured.single
              as Metric;
      expect(saved, same(metric));
      expect(metric.updatedAt!.isBefore(before), isFalse);
      expect(metric.updatedAt!.isAfter(after), isFalse);
    });

    test('12 meses mostra todos os pontos no gráfico', () async {
      networkReturns([
        for (var day = 1; day <= 90; day++)
          SelicPoint(date: DateTime(2026, 8, day), value: 15),
      ]);

      final metric = (await useCase.getSelic(
        SelicPeriod.months12,
      )).getOrNull()!;

      expect(metric.sparklineData, hasLength(90));
    });

    test('5 anos reduz o gráfico a um ponto por mês e calcula a taxa e a '
        'variação pela série inteira', () async {
      final end = DateTime(2026, 11, 3);
      networkReturns([
        for (
          var day = DateTime(2021, 11, 3);
          day.isBefore(end);
          day = DateTime(day.year, day.month, day.day + 1)
        )
          SelicPoint(date: day, value: 15),
        SelicPoint(date: end, value: 14.75),
      ]);

      final metric = (await useCase.getSelic(SelicPeriod.years5)).getOrNull()!;

      expect(metric.sparklineData, hasLength(SelicMonthlyChart.maxPoints));
      expect(metric.sparklineDates, hasLength(SelicMonthlyChart.maxPoints));
      expect(metric.sparklineDates.last, end);
      expect(metric.anualRate, 14.75);
      expect(metric.variationPercent, -0.25);
      expect(metric.lastDate, end);
      verify(() => cache.save(SelicPeriod.years5, any())).called(1);
    });

    test('falha ao gravar o cache não derruba o valor da rede', () async {
      networkReturns([SelicPoint(date: DateTime(2026, 11, 3), value: 14.75)]);
      when(() => cache.save(any(), any())).thenThrow(Exception('disco cheio'));

      final result = await useCase.getSelic(SelicPeriod.months12);

      expect(result.getOrNull()!.anualRate, 14.75);
    });
  });

  group('rede com falha', () {
    test('com cache, devolve o valor salvo marcado como offline', () async {
      networkFails();
      when(
        () => cache.read(SelicPeriod.months12),
      ).thenAnswer((_) async => cached());

      final metric = (await useCase.getSelic(
        SelicPeriod.months12,
      )).getOrNull()!;

      expect(metric.offline, isTrue);
      expect(metric.anualRate, 15);
      expect(metric.updatedAt, DateTime(2026, 10, 21));
      verifyNever(() => cache.save(any(), any()));
    });

    test('sem cache, devolve o erro da rede', () async {
      networkFails();

      final result = await useCase.getSelic(SelicPeriod.years5);

      expect(result.getErrorOrNull(), ServerErrorMessages.connectionError);
      verify(() => cache.read(SelicPeriod.years5)).called(1);
    });

    test('o cache de um período não serve para o outro', () async {
      networkFails();
      when(
        () => cache.read(SelicPeriod.months12),
      ).thenAnswer((_) async => cached());

      final result = await useCase.getSelic(SelicPeriod.years5);

      expect(result.isError, isTrue);
    });
  });

  group('resposta sem pontos válidos', () {
    test('com cache, devolve o valor salvo marcado como offline', () async {
      networkReturns([]);
      when(
        () => cache.read(SelicPeriod.months12),
      ).thenAnswer((_) async => cached());

      final metric = (await useCase.getSelic(
        SelicPeriod.months12,
      )).getOrNull()!;

      expect(metric.offline, isTrue);
      expect(metric.anualRate, 15);
      verifyNever(() => cache.save(any(), any()));
    });

    test('sem cache, devolve resposta inválida', () async {
      networkReturns([]);

      final result = await useCase.getSelic(SelicPeriod.months12);

      expect(result.getErrorOrNull(), ServerErrorMessages.invalidResponse);
      verifyNever(() => cache.save(any(), any()));
    });
  });
}
