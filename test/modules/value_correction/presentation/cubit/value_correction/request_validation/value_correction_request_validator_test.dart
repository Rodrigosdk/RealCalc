import 'package:flutter_test/flutter_test.dart';
import 'package:real_calc/modules/value_correction/domain/enum/correction_index.dart';
import 'package:real_calc/modules/value_correction/domain/validation/value_correction_validation.dart';
import 'package:real_calc/modules/value_correction/presentation/cubit/value_correction/request_validation/value_correction_request_validator.dart';

import '../../../../../../common_test_utilities/entities/value_correction_builder.dart';

void main() {
  late ValueCorrectionRequestValidator validator;

  setUp(() {
    validator = ValueCorrectionRequestValidator(ValueCorrectionValidation());
  });

  group('ValueCorrectionRequestValidator', () {
    test('aceita período válido', () {
      expect(
        validator.validate(
          index: CorrectionIndex.ipca,
          params: ValueCorrectionBuilder.build(
            initial: DateTime(2024, 1),
            end: DateTime(2024, 12),
          ),
        ),
        isNull,
      );
    });

    test('prioriza mensagem de disponibilidade mínima do índice', () {
      expect(
        validator.validate(
          index: CorrectionIndex.ipcaE,
          params: ValueCorrectionBuilder.build(
            initial: DateTime(1991, 12),
            end: DateTime(1992, 1),
          ),
        ),
        CorrectionIndex.ipcaE.availabilityMessage,
      );
    });

    test('devolve a mensagem da validação de parâmetros', () {
      expect(
        validator.validate(
          index: CorrectionIndex.ipca,
          params: ValueCorrectionBuilder.build(
            initial: DateTime(2024, 2),
            end: DateTime(2024, 1),
          ),
        ),
        'A data inicial não pode ser maior do que a data final. Por favor, corrija o intervalo selecionado.',
      );
    });

    test('rejeita períodos acima do limite de dez anos', () {
      expect(
        validator.validate(
          index: CorrectionIndex.ipca,
          params: ValueCorrectionBuilder.build(
            initial: DateTime(2010, 1),
            end: DateTime(2020, 2),
          ),
        ),
        'O período entre as datas não pode ser superior a 10 anos exatos.',
      );
    });
  });
}
