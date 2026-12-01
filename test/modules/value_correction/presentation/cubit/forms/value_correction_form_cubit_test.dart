import 'package:flutter_test/flutter_test.dart';
import 'package:real_calc/modules/value_correction/domain/enum/correction_index.dart';
import 'package:real_calc/modules/value_correction/domain/enum/date_granularity.dart';
import 'package:real_calc/modules/value_correction/presentation/cubit/forms/value_correction_form_cubit.dart';
import 'package:real_calc/modules/value_correction/presentation/cubit/forms/value_correction_form_state.dart';
import 'package:real_calc/modules/value_correction/presentation/cubit/forms/date_formatting/correction_form_input_formatter.dart';
import 'package:real_calc/modules/value_correction/presentation/cubit/forms/date_parsing/correction_form_date_parser.dart';
import 'package:real_calc/modules/value_correction/presentation/cubit/forms/validation/correction_form_validator.dart';

void main() {
  late ValueCorrectionFormCubit cubit;

  setUp(() {
    cubit = ValueCorrectionFormCubit(
      CorrectionFormInputFormatter(),
      CorrectionFormValidator(CorrectionFormDateParser()),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test('CDI mostra percentual e outros índices não', () {
    cubit.setIndex(CorrectionIndex.cdi);
    expect(cubit.state.showsPercentage, isTrue);

    cubit.setIndex(CorrectionIndex.ipca);
    expect(cubit.state.showsPercentage, isFalse);
  });

  test('troca de índice mensal para diário muda a granularidade', () {
    cubit.setIndex(CorrectionIndex.ipca);
    expect(cubit.state.dateGranularity, DateGranularity.month);

    cubit.setIndex(CorrectionIndex.cdi);
    expect(cubit.state.dateGranularity, DateGranularity.day);
  });

  test('data inicial e final não podem ser maiores que a data atual', () {
    cubit.setIndex(CorrectionIndex.ipca);

    final nextMonth = DateTime.now().add(const Duration(days: 32));
    final nextMonthText =
        '${nextMonth.month.toString().padLeft(2, '0')}/${nextMonth.year}';

    cubit.changed(ValueCorrectionField.initialDate, nextMonthText);
    cubit.changed(ValueCorrectionField.finalDate, nextMonthText);

    expect(
      cubit.state.fieldErrors[ValueCorrectionField.initialDate],
      'A data inicial não pode ser superior à data atual.',
    );
    expect(
      cubit.state.fieldErrors[ValueCorrectionField.finalDate],
      'A data final não pode ser superior à data atual.',
    );
  });

  test(
    'a data mínima acompanha a disponibilidade e a granularidade do índice',
    () {
      cubit.setIndex(CorrectionIndex.ipcaE);
      cubit.changed(ValueCorrectionField.initialDate, '12/1991');
      cubit.changed(ValueCorrectionField.finalDate, '01/1992');

      expect(cubit.state.fieldErrors[ValueCorrectionField.initialDate], isNull);
      expect(
        cubit.state.warningBannerMessage,
        'O índice IPCA-E possui dados a partir de 01/1992.',
      );
      expect(cubit.state.canCalculate, isFalse);

      cubit.setIndex(CorrectionIndex.igpM);
      cubit.changed(ValueCorrectionField.initialDate, '01/2015');
      cubit.changed(ValueCorrectionField.finalDate, '12/2020');

      expect(cubit.state.fieldErrors[ValueCorrectionField.initialDate], isNull);
      expect(cubit.state.warningBannerMessage, isEmpty);
      expect(cubit.state.canCalculate, isTrue);
    },
  );

  test('o período aceita exatamente dez anos e rejeita qualquer extensão', () {
    cubit.setIndex(CorrectionIndex.ipca);
    cubit.changed(ValueCorrectionField.initialDate, '01/2010');
    cubit.changed(ValueCorrectionField.finalDate, '01/2020');

    expect(cubit.state.fieldErrors[ValueCorrectionField.finalDate], isNull);
    expect(cubit.state.canCalculate, isTrue);

    cubit.changed(ValueCorrectionField.finalDate, '02/2020');

    expect(cubit.state.fieldErrors[ValueCorrectionField.finalDate], isNull);
    expect(
      cubit.state.warningBannerMessage,
      'O período entre as datas não pode ser superior a 10 anos exatos.',
    );
    expect(cubit.state.canCalculate, isFalse);
  });

  test(
    'a mensagem fica no campo que foi editado por último quando a ordem das datas fica inválida',
    () {
      cubit.setIndex(CorrectionIndex.ipca);
      cubit.changed(ValueCorrectionField.initialDate, '12/2025');
      cubit.changed(ValueCorrectionField.finalDate, '01/2025');

      expect(cubit.state.fieldErrors[ValueCorrectionField.initialDate], isNull);
      expect(
        cubit.state.fieldErrors[ValueCorrectionField.finalDate],
        'A data final deve ser posterior ou igual à data inicial.',
      );
    },
  );

  test(
    'a mensagem de ordem inválida some quando o campo corrigido fica válido novamente',
    () {
      cubit.setIndex(CorrectionIndex.ipca);
      cubit.changed(ValueCorrectionField.initialDate, '12/2025');
      cubit.changed(ValueCorrectionField.finalDate, '01/2025');

      expect(
        cubit.state.fieldErrors[ValueCorrectionField.finalDate],
        'A data final deve ser posterior ou igual à data inicial.',
      );

      cubit.changed(ValueCorrectionField.finalDate, '12/2025');

      expect(cubit.state.fieldErrors[ValueCorrectionField.initialDate], isNull);
      expect(cubit.state.fieldErrors[ValueCorrectionField.finalDate], isNull);
    },
  );

  test('clear limpa tudo', () {
    cubit.setIndex(CorrectionIndex.cdi);
    cubit.changed(ValueCorrectionField.initialDate, '01/01/2024');
    cubit.changed(ValueCorrectionField.finalDate, '31/01/2024');
    cubit.changed(ValueCorrectionField.percentage, '100');
    cubit.changed(ValueCorrectionField.value, '123,45');

    cubit.clear();

    expect(cubit.state.index, isNull);
    expect(cubit.state.initialDate, isEmpty);
    expect(cubit.state.finalDate, isEmpty);
    expect(cubit.state.percentage, isEmpty);
    expect(cubit.state.value, isEmpty);
    expect(cubit.state.canCalculate, isFalse);
  });

  test('apagar uma data inválida limpa a mensagem de erro', () {
    cubit.setIndex(CorrectionIndex.ipca);
    cubit.changed(ValueCorrectionField.initialDate, '99/2024');

    expect(
      cubit.state.fieldErrors[ValueCorrectionField.initialDate],
      isNotNull,
    );

    cubit.changed(ValueCorrectionField.initialDate, '');

    expect(cubit.state.fieldErrors[ValueCorrectionField.initialDate], isNull);
  });

  test('trocar para um índice diário converte as datas e põe 100% no CDI', () {
    cubit.setIndex(CorrectionIndex.ipca);
    cubit.changed(ValueCorrectionField.initialDate, '02/2024');
    cubit.changed(ValueCorrectionField.finalDate, '03/2024');

    cubit.setIndex(CorrectionIndex.cdi);

    expect(cubit.state.initialDate, '01/02/2024');
    expect(cubit.state.finalDate, '01/03/2024');
    expect(cubit.state.percentage, '100');

    cubit.setIndex(CorrectionIndex.ipca);

    expect(cubit.state.initialDate, '02/2024');
    expect(cubit.state.percentage, isEmpty);
  });

  test('texto igual ao do estado não emite nada', () async {
    cubit.setIndex(CorrectionIndex.ipca);
    cubit.changed(ValueCorrectionField.value, '10,00');
    final states = <ValueCorrectionFormState>[];
    final subscription = cubit.stream.listen(states.add);

    cubit.changed(ValueCorrectionField.value, '10,00');
    await Future<void>.delayed(Duration.zero);

    expect(states, isEmpty);
    await subscription.cancel();
  });
}
