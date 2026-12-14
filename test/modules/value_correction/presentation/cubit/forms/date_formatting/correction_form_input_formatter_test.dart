import 'package:flutter_test/flutter_test.dart';
import 'package:real_calc/modules/value_correction/domain/enum/correction_index.dart';
import 'package:real_calc/modules/value_correction/presentation/cubit/forms/date_formatting/correction_form_input_formatter.dart';

void main() {
  late CorrectionFormInputFormatter formatter;

  setUp(() {
    formatter = CorrectionFormInputFormatter();
  });

  group('CorrectionFormInputFormatter', () {
    test('converte datas mensais para formato diário quando necessário', () {
      expect(
        formatter.normalizeDate('02/2024', CorrectionIndex.cdi),
        '01/02/2024',
      );
      expect(
        formatter.normalizeDate('03/2024', CorrectionIndex.cdi),
        '01/03/2024',
      );
    });

    test('converte datas diárias para formato mensal quando necessário', () {
      expect(
        formatter.normalizeDate('15/02/2024', CorrectionIndex.ipca),
        '02/2024',
      );
      expect(
        formatter.normalizeDate('29/02/2024', CorrectionIndex.ipca),
        '02/2024',
      );
    });

    test('mantém a data que já está no formato do índice ou vazia', () {
      expect(
        formatter.normalizeDate('15/02/2024', CorrectionIndex.cdi),
        '15/02/2024',
      );
      expect(
        formatter.normalizeDate('02/2024', CorrectionIndex.ipca),
        '02/2024',
      );
      expect(formatter.normalizeDate('', CorrectionIndex.cdi), '');
    });

    test('define percentual padrão para CDI e limpa para outros índices', () {
      expect(formatter.defaultPercentage(CorrectionIndex.cdi), '100');
      expect(formatter.defaultPercentage(CorrectionIndex.ipca), isEmpty);
    });
  });
}
