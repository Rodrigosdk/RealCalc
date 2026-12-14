import 'package:flutter_test/flutter_test.dart';
import 'package:real_calc/core/errors/failures.dart';
import 'package:real_calc/core/errors/messages.dart';
import 'package:real_calc/modules/value_correction/domain/entities/series_point.dart';
import 'package:real_calc/modules/value_correction/domain/enum/correction_index.dart';
import 'package:real_calc/modules/value_correction/domain/enum/series_kind.dart';
import 'package:real_calc/modules/value_correction/domain/validation/value_correction_validation.dart';
import 'package:real_calc/modules/value_correction/use_cases/calculate_value_correction.dart';
import 'package:real_calc/modules/value_correction/use_cases/correction/data_preparation/correction_data_preparer.dart';
import 'package:real_calc/modules/value_correction/use_cases/correction/data_validation/correction_data_validator.dart';
import 'package:real_calc/modules/value_correction/use_cases/correction/rate_calculation/correction_rate_calculator.dart';
import 'package:real_calc/modules/value_correction/use_cases/correction/series_filtering/correction_period_series_filter.dart';
import 'package:real_calc/modules/value_correction/use_cases/correction/series_selection/correction_index_series_selector.dart';

import '../../../common_test_utilities/entities/series_point_builder.dart';
import '../../../common_test_utilities/entities/value_correction_builder.dart';

void main() {
  CalculateValueCorrection createUseCase() {
    final rateCalculator = CorrectionRateCalculator();
    final periodFilter = CorrectionPeriodSeriesFilter();
    return CalculateValueCorrection(
      CorrectionDataPreparer(
        CorrectionDataValidator(ValueCorrectionValidation()),
        periodFilter,
        CorrectionIndexSeriesSelector(rateCalculator, periodFilter),
      ),
      rateCalculator,
    );
  }

  /// Poupança de 08/2024 a 12/2025, com um ponto por dia. Só os aniversários
  /// (dia 1) têm a taxa do mês; os outros dias têm uma taxa que não deve entrar.
  List<SeriesPoint> savingsSeries() {
    const anniversaryRates = [
      0.5711, 0.5678, 0.5982, 0.5652, 0.5826, // 08 a 12/2024
      0.6698, 0.6331, 0.6097, 0.6697, 0.6721, 0.6707, // 01 a 06/2025
      0.6767, 0.6731, 0.6751, 0.6767, 0.6642, 0.6751, // 07 a 12/2025
    ];
    final series = <SeriesPoint>[];
    var date = DateTime(2024, 8, 1);
    final end = DateTime(2025, 12, 1);
    while (!date.isAfter(end)) {
      final month = (date.year - 2024) * 12 + date.month - 8;
      series.add(
        date.day == 1
            ? SeriesPoint(
                date: date,
                periodEnd: DateTime(date.year, date.month + 1, 1),
                value: anniversaryRates[month],
              )
            : SeriesPoint(
                date: date,
                periodEnd: date.add(const Duration(days: 30)),
                value: 0.67,
              ),
      );
      date = date.add(const Duration(days: 1));
    }
    return series;
  }

  group('CalculateValueCorrection', () {
    test('valor corrigido acima de R\$ 1 trilhão devolve erro', () {
      final useCase = createUseCase();
      final result = useCase.call(
        params: ValueCorrectionBuilder.build(originalValue: 9.9e11),
        series: [
          SeriesPoint(date: DateTime(2024, 1, 1), value: 2),
          SeriesPoint(date: DateTime(2024, 2, 1), value: 3),
        ],
        type: SeriesKind.monthlyVariation,
      );

      expect(
        result.getErrorOrNull()!.message.single,
        ValueCorrectionValidationMessage.resultOutOfRange,
      );
    });

    test('valor corrigido até R\$ 1 trilhão continua calculando', () {
      final useCase = createUseCase();
      final result = useCase.call(
        params: ValueCorrectionBuilder.build(originalValue: 9.5e11),
        series: [
          SeriesPoint(date: DateTime(2024, 1, 1), value: 2),
          SeriesPoint(date: DateTime(2024, 2, 1), value: 3),
        ],
        type: SeriesKind.monthlyVariation,
      );

      expect(result.isSuccess, isTrue);
    });

    test('calcula o fator para variação mensal', () {
      final params = ValueCorrectionBuilder.build();
      final useCase = createUseCase();
      final result = useCase.call(
        params: params,
        series: [
          SeriesPoint(date: DateTime(2024, 1, 1), value: 2),
          SeriesPoint(date: DateTime(2024, 2, 1), value: 3),
        ],
        type: SeriesKind.monthlyVariation,
      );

      expect(result.isSuccess, isTrue);
      final valueCorrection = result.getOrNull();
      expect(valueCorrection, isNotNull);
      expect(valueCorrection!.factor, closeTo(1.0506, 1e-9));
      expect(valueCorrection.variation, closeTo(5.06, 1e-9));
      expect(valueCorrection.adjustedValue, closeTo(1050.6, 1e-9));
    });

    test('calcula taxa diária no intervalo (data inicial, data final]', () {
      final useCase = createUseCase();
      final firstResult = useCase.call(
        params: ValueCorrectionBuilder.build(percentage: 100),
        series: [
          SeriesPoint(date: DateTime(2024, 1, 1), value: 1),
          SeriesPoint(date: DateTime(2024, 1, 2), value: 2),
        ],
        type: SeriesKind.dailyRate,
      );

      final secondResult = useCase.call(
        params: ValueCorrectionBuilder.build(percentage: 80),
        series: [
          SeriesPoint(date: DateTime(2024, 1, 1), value: 1),
          SeriesPoint(date: DateTime(2024, 1, 2), value: 2),
        ],
        type: SeriesKind.dailyRate,
      );

      expect(firstResult.isSuccess, isTrue);
      expect(secondResult.isSuccess, isTrue);
      expect(firstResult.getOrNull()!.factor, closeTo(1.02, 1e-9));
      expect(secondResult.getOrNull()!.factor, closeTo(1.016, 1e-9));
      expect(
        secondResult.getOrNull()!.factor,
        lessThan(firstResult.getOrNull()!.factor),
      );
    });

    test('Selic: reproduz o fator oficial 1,03533284 em out-dez/2025', () {
      const dailyRate = 0.055131;
      final start = DateTime(2025, 10, 1);
      final series = SeriesPointBuilder.buildDaily(
        start,
        List.filled(64, dailyRate),
      );

      final result = createUseCase().call(
        params: ValueCorrectionBuilder.build(
          initial: start,
          end: DateTime(2025, 12, 31),
          percentage: 100,
        ),
        series: series,
        type: SeriesKind.dailyRate,
      );

      expect(result.isSuccess, isTrue);
      expect(result.getOrNull()!.factor, closeTo(1.0353328397522692, 1e-12));
    });

    test('intervalo diário na mesma data tem fator 1', () {
      final date = DateTime(2025, 10, 1);
      final result = createUseCase().call(
        params: ValueCorrectionBuilder.build(initial: date, end: date),
        series: [SeriesPoint(date: date, value: 0.055131)],
        type: SeriesKind.dailyRate,
      );

      expect(result.isSuccess, isTrue);
      expect(result.getOrNull()!.factor, 1);
    });

    test(
      'case de referência: IGP-M de 01/2015 a 12/2020 reproduz a Calculadora do Cidadão',
      () {
        const monthlyRates = '''
          0.7647618382, 0.2705864365, 0.9808441075, 1.1656857512, 0.4063001692, 0.6715458172,
          0.6911045826, 0.2755675908, 0.9461909183, 1.8911533913, 1.5242249087, 0.4874187975,
          1.1370339879, 1.2905810339, 0.5117747748, 0.3281660945, 0.8184376735, 1.6875411382,
          0.1752114780, 0.1467980160, 0.1970707838, 0.1572552040, -0.0265986956, 0.5400211630,
          0.6408550379, 0.0836911870, 0.0147125277, -1.0956218656, -0.9318589524, -0.6662499732,
          -0.7160603878, 0.0958422781, 0.4681998128, 0.1964782206, 0.5243019585, 0.8873239653,
          0.7550250130, 0.0731715412, 0.6351470125, 0.5697173435, 1.3781659311, 1.8672336349,
          0.5067165546, 0.6999138921, 1.5243480975, 0.8859122959, -0.4895058190, -1.0801688000,
          0.0066436636, 0.8846793161, 1.2553467825, 0.9186295414, 0.4454675833, 0.7952552229,
          0.3961154951, -0.6668950800, -0.0054318158, 0.6750755742, 0.3001350270, 2.0918341273,
          0.4770047108, -0.0406433182, 1.2440600559, 0.8022976831, 0.2800407659, 1.5570051776,
          2.2278336608, 2.7441632524, 4.3407948692, 3.2314190240, 3.2773938796, 0.9581082789
        ''';
        final rates = monthlyRates
            .split(',')
            .map((value) => double.parse(value.trim()))
            .toList();
        final series = SeriesPointBuilder.buildMonthly(DateTime(2015), rates);

        final result = createUseCase().call(
          params: ValueCorrectionBuilder.build(
            index: CorrectionIndex.igpM,
            initial: DateTime(2015, 1, 1),
            end: DateTime(2020, 12, 1),
          ),
          series: series,
          type: SeriesKind.monthlyVariation,
        );

        expect(result.isSuccess, isTrue);
        expect(result.getOrNull()!.factor, closeTo(1.67455430, 1e-7));
      },
    );

    test(
      'case de referência: IPCA de 01/2003 a 01/2003 produz fator 1,0225',
      () {
        final result = createUseCase().call(
          params: ValueCorrectionBuilder.build(
            initial: DateTime(2003, 1, 1),
            end: DateTime(2003, 1, 1),
            originalValue: 1000,
          ),
          series: [SeriesPoint(date: DateTime(2003, 1, 1), value: 2.25)],
          type: SeriesKind.monthlyVariation,
        );

        expect(result.isSuccess, isTrue);
        expect(result.getOrNull()!.factor, closeTo(1.0225, 1e-12));
      },
    );

    test(
      'case de referência: IPCA de 01/2003 a 12/2003 produz fator 1,0929994',
      () {
        final monthlyRate = 0.7437997182806688;
        final series = SeriesPointBuilder.buildMonthly(
          DateTime(2003),
          List.filled(12, monthlyRate),
        );

        final result = createUseCase().call(
          params: ValueCorrectionBuilder.build(
            initial: DateTime(2003, 1, 1),
            end: DateTime(2003, 12, 1),
            originalValue: 1000,
          ),
          series: series,
          type: SeriesKind.monthlyVariation,
        );

        expect(result.isSuccess, isTrue);
        expect(result.getOrNull()!.factor, closeTo(1.0929994, 1e-7));
      },
    );

    test(
      'case de referência: INPC de 01/1994 a 06/1994 com valor 1000 produz 8591,50',
      () {
        final monthlyRate = 43.11269684741077;
        final series = SeriesPointBuilder.buildMonthly(
          DateTime(1994),
          List.filled(6, monthlyRate),
        );

        final result = createUseCase().call(
          params: ValueCorrectionBuilder.build(
            initial: DateTime(1994, 1, 1),
            end: DateTime(1994, 6, 1),
            originalValue: 1000,
          ),
          series: series,
          type: SeriesKind.monthlyVariation,
        );

        expect(result.isSuccess, isTrue);
        expect(result.getOrNull()!.adjustedValue, closeTo(8591.5, 1e-6));
      },
    );

    test(
      'case de referência: INPC de 01/1989 a 05/1989 produz fator 2,1046',
      () {
        final monthlyRate = 16.046998792301913;
        final series = SeriesPointBuilder.buildMonthly(
          DateTime(1989),
          List.filled(5, monthlyRate),
        );

        final result = createUseCase().call(
          params: ValueCorrectionBuilder.build(
            initial: DateTime(1989, 1, 1),
            end: DateTime(1989, 5, 1),
            originalValue: 1000,
          ),
          series: series,
          type: SeriesKind.monthlyVariation,
        );

        expect(result.isSuccess, isTrue);
        expect(result.getOrNull()!.factor, closeTo(2.1046, 1e-7));
      },
    );

    test(
      'calcula fator para taxa de período usando encadeamento acumulado',
      () {
        final result = createUseCase().call(
          params: ValueCorrectionBuilder.build(
            initial: DateTime(2024, 1, 1),
            end: DateTime(2024, 3, 1),
            originalValue: 1000,
          ),
          series: SeriesPointBuilder.buildMonthly(DateTime(2024, 1), [1, 2, 3]),
          type: SeriesKind.periodRate,
        );

        expect(result.isSuccess, isTrue);
        expect(result.getOrNull()!.factor, closeTo(1.061106, 1e-9));
        expect(result.getOrNull()!.adjustedValue, closeTo(1061.106, 1e-9));
      },
    );

    test(
      'TR acumula períodos consecutivos sem multiplicar taxas sobrepostas',
      () {
        final start = DateTime(2025, 10, 1);
        final end = DateTime(2025, 12, 31);
        final result = createUseCase().call(
          params: ValueCorrectionBuilder.build(
            index: CorrectionIndex.tr,
            initial: start,
            end: end,
          ),
          series: [
            SeriesPoint(
              date: DateTime(2025, 10, 1),
              periodEnd: DateTime(2025, 10, 31),
              value: 0.1738,
            ),
            SeriesPoint(
              date: DateTime(2025, 10, 1),
              periodEnd: DateTime(2025, 11, 1),
              value: 0.1758,
            ),
            SeriesPoint(
              date: DateTime(2025, 11, 1),
              periodEnd: DateTime(2025, 12, 1),
              value: 0.1634,
            ),
            SeriesPoint(
              date: DateTime(2025, 12, 1),
              periodEnd: DateTime(2025, 12, 31),
              value: 0.1723,
            ),
            SeriesPoint(
              date: DateTime(2025, 12, 1),
              periodEnd: DateTime(2026, 1, 1),
              value: 0.1742,
            ),
            SeriesPoint(
              date: DateTime(2025, 12, 31),
              periodEnd: DateTime(2026, 1, 31),
              value: 0.1738,
            ),
          ],
          type: SeriesKind.periodRate,
        );

        expect(result.isSuccess, isTrue);
        expect(result.getOrNull()!.factor, closeTo(1.00511520, 4e-6));
      },
    );

    test('Poupança Nova reproduz fator oficial sem taxas das datas-limite', () {
      final series = savingsSeries();
      final end = DateTime(2025, 12, 1);

      final result = createUseCase().call(
        params: ValueCorrectionBuilder.build(
          index: CorrectionIndex.poupancaNova,
          initial: DateTime(2024, 8, 1),
          end: end,
        ),
        series: series,
        type: SeriesKind.periodRate,
      );

      expect(result.isSuccess, isTrue);
      expect(result.getOrNull()!.factor, closeTo(1.10047240, 5e-8));
    });

    test('Poupança Velha inclui o período inicial nos aniversários', () {
      final series = savingsSeries();
      final end = DateTime(2025, 12, 1);

      final result = createUseCase().call(
        params: ValueCorrectionBuilder.build(
          index: CorrectionIndex.poupancaVelha,
          initial: DateTime(2024, 8, 1),
          end: end,
        ),
        series: series,
        type: SeriesKind.periodRate,
      );

      expect(result.isSuccess, isTrue);
      expect(result.getOrNull()!.factor, closeTo(1.1067571662922076, 1e-12));
    });

    test('Poupança Velha inclui a taxa da data inicial e exclui a final', () {
      final result = createUseCase().call(
        params: ValueCorrectionBuilder.build(
          index: CorrectionIndex.poupancaVelha,
          initial: DateTime(2001, 1, 1),
          end: DateTime(2001, 2, 1),
        ),
        series: [
          SeriesPoint(
            date: DateTime(2001, 1, 1),
            periodEnd: DateTime(2001, 2, 1),
            value: 0.6376,
          ),
          SeriesPoint(
            date: DateTime(2001, 2, 1),
            periodEnd: DateTime(2001, 3, 1),
            value: 0.6611,
          ),
        ],
        type: SeriesKind.periodRate,
      );

      expect(result.isSuccess, isTrue);
      expect(result.getOrNull()!.factor, closeTo(1.006376, 1e-12));
    });

    test('calcula fator para taxa legal em juros simples', () {
      final result = createUseCase().call(
        params: ValueCorrectionBuilder.build(
          initial: DateTime(2024, 11, 1),
          end: DateTime(2024, 12, 1),
          originalValue: 1000,
        ),
        series: [SeriesPoint(date: DateTime(2024, 11, 1), value: 0.385874)],
        type: SeriesKind.simpleMonthlyRate,
      );

      expect(result.isSuccess, isTrue);
      expect(result.getOrNull()!.factor, closeTo(1.00385874, 1e-9));
      expect(result.getOrNull()!.adjustedValue, closeTo(1003.85874, 1e-9));
    });

    test('Taxa Legal acumula mensalmente os dados SGS 29543', () {
      final result = createUseCase().call(
        params: ValueCorrectionBuilder.build(
          index: CorrectionIndex.taxaLegal,
          initial: DateTime(2025, 10, 1),
          end: DateTime(2026, 1, 1),
        ),
        series: SeriesPointBuilder.buildMonthly(DateTime(2025, 10), [
          0.736394,
          1.093764,
          0.851001,
        ]),
        type: SeriesKind.simpleMonthlyRate,
      );

      expect(result.isSuccess, isTrue);
      expect(result.getOrNull()!.factor, closeTo(1.02681159, 1e-12));
    });

    test('Taxa Legal aplica pro rata die em meses parciais', () {
      final result = createUseCase().call(
        params: ValueCorrectionBuilder.build(
          index: CorrectionIndex.taxaLegal,
          initial: DateTime(2025, 10, 1),
          end: DateTime(2025, 12, 31),
        ),
        series: SeriesPointBuilder.buildMonthly(DateTime(2025, 10), [
          0.736394,
          1.093764,
          0.851001,
        ]),
        type: SeriesKind.simpleMonthlyRate,
      );

      expect(result.isSuccess, isTrue);
      expect(result.getOrNull()!.factor, closeTo(1.02653707, 1e-12));
    });

    test('Taxa Legal reproduz 10,927298% de 30/08/2024 a 31/12/2025', () {
      final result = createUseCase().call(
        params: ValueCorrectionBuilder.build(
          index: CorrectionIndex.taxaLegal,
          initial: DateTime(2024, 8, 30),
          end: DateTime(2025, 12, 31),
        ),
        series: SeriesPointBuilder.buildMonthly(DateTime(2024, 8), [
          0.605306,
          0.676227,
          0.704241,
          0.385874,
          0.171924,
          0.589427,
          0.902209,
          0,
          0.321969,
          0.6232,
          0.775982,
          0.83488,
          0.942622,
          1.305984,
          0.736394,
          1.093764,
          0.851001,
        ]),
        type: SeriesKind.simpleMonthlyRate,
      );

      expect(result.isSuccess, isTrue);
      expect(result.getOrNull()!.variation, closeTo(10.927298, 1e-6));
      expect(result.getOrNull()!.factor, closeTo(1.10927298, 1e-8));
    });

    test(
      'retorna erro quando não há pontos na série para o período informado',
      () {
        final result = createUseCase().call(
          params: ValueCorrectionBuilder.build(
            initial: DateTime(2024, 2, 1),
            end: DateTime(2024, 2, 10),
          ),
          series: [
            SeriesPoint(date: DateTime(2024, 1, 1), value: 2),
            SeriesPoint(date: DateTime(2024, 1, 2), value: 3),
          ],
          type: SeriesKind.monthlyVariation,
        );

        expect(result.isError, isTrue);
        expect(result.getErrorOrNull(), isA<ValidationFailure>());
        expect(
          result.getErrorOrNull()!.message,
          contains(ValueCorrectionValidationMessage.invalidPeriod),
        );
      },
    );
  });
}
