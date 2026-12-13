import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:real_calc/core/seed_works/network.dart';
import 'package:real_calc/core/themes/app_theme.dart';
import 'package:real_calc/modules/value_correction/domain/repositories/i_correction_series_repository.dart';
import 'package:real_calc/modules/value_correction/infrastructure/repositories/sgs_repository.dart';
import 'package:real_calc/modules/value_correction/module.dart';
import 'package:real_calc/modules/value_correction/presentation/cubit/forms/value_correction_form_cubit.dart';
import 'package:real_calc/modules/value_correction/presentation/cubit/value_correction/value_correction_cubit.dart';
import 'package:real_calc/modules/value_correction/presentation/pages/value_correction_page.dart';
import 'package:real_calc/modules/value_correction/use_cases/calculate_value_correction.dart';
import 'package:real_calc/modules/value_correction/use_cases/i_calculate_value_correction.dart';

import '../../fake_network.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR', null);
  });

  group('ValueCorrectionModule Tests', () {
    setUp(() {
      Modular.init(ValueCorrectionModule());
      Modular.replaceInstance<Network>(FakeNetwork());
    });

    tearDown(() {
      Modular.destroy();
    });

    test('deve resolver o caso de uso e o repositório das séries', () {
      expect(
        Modular.get<ICalculateValueCorrection>(),
        isA<CalculateValueCorrection>(),
      );
      expect(Modular.get<ICorrectionSeriesRepository>(), isA<SgsRepository>());
    });

    test('cada rota recebe cubits novos, não os que o BlocProvider fechou', () {
      final calculation = Modular.get<ValueCorrectionCubit>();
      final form = Modular.get<ValueCorrectionFormCubit>();
      addTearDown(calculation.close);
      addTearDown(form.close);

      final nextCalculation = Modular.get<ValueCorrectionCubit>();
      final nextForm = Modular.get<ValueCorrectionFormCubit>();
      addTearDown(nextCalculation.close);
      addTearDown(nextForm.close);

      expect(nextCalculation, isNot(same(calculation)));
      expect(nextForm, isNot(same(form)));
    });

    testWidgets(
      'Deve conseguir resolver e renderizar a ValueCorrectionPage através da rota base',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: Modular.routerConfig,
          ),
        );

        await tester.pumpAndSettle();

        expect(find.byType(ValueCorrectionPage), findsOneWidget);
      },
    );
  });
}
