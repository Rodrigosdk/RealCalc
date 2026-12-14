import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_calc/core/seed_works/network.dart';
import 'package:real_calc/core/themes/app_theme.dart';
import 'package:real_calc/modules/home/presentation/cubit/greeting_cubit.dart';
import 'package:real_calc/modules/home/presentation/cubit/selic_cubit.dart';
import 'package:real_calc/modules/metrics/use_cases/selic/i_selic_use_case.dart';
import 'package:real_calc/modules/metrics/use_cases/selic/selic_use_case.dart';
import 'package:real_calc/modules/home/module.dart';
import 'package:real_calc/modules/home/presentation/page/page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../common_test_utilities/network/fake_network.dart';

void main() {
  group('HomeModule Tests', () {
    // Um só para o grupo: o Modular guarda os módulos importados mesmo depois
    // do destroy, então a Selic continuaria com o fake do primeiro teste.
    final network = FakeNetwork();

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      network.requestedUrls.clear();
      Modular.init(HomeModule());
      Modular.replaceInstance<Network>(network);
    });

    tearDown(() {
      Modular.destroy();
    });

    test('deve resolver os cubits da Home e o caso de uso da Selic', () {
      final greeting = Modular.get<GreetingCubit>();
      final selic = Modular.get<SelicCubit>();
      addTearDown(greeting.close);
      addTearDown(selic.close);

      expect(greeting, isA<GreetingCubit>());
      expect(selic, isA<SelicCubit>());
      expect(Modular.get<ISelicUseCase>(), isA<SelicUseCase>());
    });

    testWidgets(
      'Deve conseguir resolver e renderizar a HomePage através da rota base',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: Modular.routerConfig,
          ),
        );

        await tester.pumpAndSettle();

        expect(find.byType(HomePage), findsOneWidget);
        // A Selic passou pelo fake, não pelo Dio.
        expect(network.requestedUrls, isNotEmpty);
      },
    );
  });
}
