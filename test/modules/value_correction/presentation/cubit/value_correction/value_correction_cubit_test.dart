import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_calc/core/errors/messages.dart';
import 'package:real_calc/core/seed_works/error.dart';
import 'package:real_calc/core/seed_works/result.dart';
import 'package:real_calc/modules/value_correction/domain/entities/series_point.dart';
import 'package:real_calc/modules/value_correction/domain/enum/correction_index.dart';
import 'package:real_calc/modules/value_correction/domain/enum/series_kind.dart';
import 'package:real_calc/modules/value_correction/domain/validation/value_correction_validation.dart';
import 'package:real_calc/modules/value_correction/presentation/cubit/value_correction/value_correction_cubit.dart';
import 'package:real_calc/modules/value_correction/presentation/cubit/value_correction/value_correction_state.dart';
import 'package:real_calc/modules/value_correction/presentation/cubit/value_correction/request_parsing/value_correction_request_parser.dart';
import 'package:real_calc/modules/value_correction/presentation/cubit/value_correction/request_validation/value_correction_request_validator.dart';
import 'package:real_calc/modules/value_correction/presentation/cubit/forms/date_parsing/correction_form_date_parser.dart';

import '../../../../../common_test_utilities/repositories/correction_series_repository_builder.dart';
import '../../../../../common_test_utilities/use_cases/calculate_value_correction_builder.dart';

void main() {
  late CorrectionSeriesRepositoryBuilder repository;
  late CalculateValueCorrectionBuilder useCase;

  setUp(() {
    repository = CorrectionSeriesRepositoryBuilder();
    useCase = CalculateValueCorrectionBuilder();
  });

  ValueCorrectionCubit createCubit() {
    return ValueCorrectionCubit(
      repository.build(),
      useCase.build(),
      ValueCorrectionRequestParser(CorrectionFormDateParser()),
      ValueCorrectionRequestValidator(ValueCorrectionValidation()),
    );
  }

  final series = [SeriesPoint(date: DateTime(2024, 1, 1), value: 1.5)];

  Matcher errorWith(Object? message) {
    return isA<ValueCorrectionError>().having(
      (state) => state.message,
      'message',
      message,
    );
  }

  group('ValueCorrectionCubit', () {
    blocTest<ValueCorrectionCubit, ValueCorrectionState>(
      'ignora o percentual no IPCA',
      setUp: () {
        repository.returns(series, index: CorrectionIndex.ipca);
        useCase.returnsParams();
      },
      build: createCubit,
      act: (cubit) => cubit.calculate(
        index: CorrectionIndex.ipca,
        initialDate: '01/2024',
        finalDate: '01/2024',
        percentage: '80',
        value: '100',
      ),
      expect: () => [
        isA<ValueCorrectionLoading>(),
        isA<ValueCorrectionCalculated>().having(
          (s) => s.result.percentage,
          'percentage',
          0,
        ),
      ],
    );

    blocTest<ValueCorrectionCubit, ValueCorrectionState>(
      'usa o percentual informado no CDI',
      setUp: () {
        repository.returns(series, index: CorrectionIndex.cdi);
        useCase.returnsParams();
      },
      build: createCubit,
      act: (cubit) => cubit.calculate(
        index: CorrectionIndex.cdi,
        initialDate: '01/01/2024',
        finalDate: '01/01/2024',
        percentage: '80',
        value: '100',
      ),
      expect: () => [
        isA<ValueCorrectionLoading>(),
        isA<ValueCorrectionCalculated>().having(
          (s) => s.result.percentage,
          'percentage',
          80,
        ),
      ],
    );

    blocTest<ValueCorrectionCubit, ValueCorrectionState>(
      'aplica 100% da taxa diária da Selic',
      setUp: () {
        repository.returns(
          series,
          index: CorrectionIndex.selic,
          start: DateTime(2024, 1, 2),
          end: DateTime(2024, 1, 3),
        );
        useCase.returnsParams();
      },
      build: createCubit,
      act: (cubit) => cubit.calculate(
        index: CorrectionIndex.selic,
        initialDate: '02/01/2024',
        finalDate: '03/01/2024',
        percentage: '',
        value: '100',
      ),
      expect: () => [
        isA<ValueCorrectionLoading>(),
        isA<ValueCorrectionCalculated>(),
      ],
      verify: (_) => expect(
        useCase.verifyCalledWith(SeriesKind.dailyRate).percentage,
        100,
      ),
    );

    blocTest<ValueCorrectionCubit, ValueCorrectionState>(
      'rejeita data inicial maior que a final sem consultar a série',
      build: createCubit,
      act: (cubit) => cubit.calculate(
        index: CorrectionIndex.ipca,
        initialDate: '02/2025',
        finalDate: '01/2025',
        percentage: '10',
        value: '100',
      ),
      expect: () => [
        isA<ValueCorrectionLoading>(),
        errorWith(
          contains('A data inicial não pode ser maior do que a data final'),
        ),
      ],
      verify: (_) => repository.verifyNeverCalled(),
    );

    blocTest<ValueCorrectionCubit, ValueCorrectionState>(
      'rejeita período superior a dez anos sem consultar a série',
      build: createCubit,
      act: (cubit) => cubit.calculate(
        index: CorrectionIndex.ipca,
        initialDate: '01/2010',
        finalDate: '02/2020',
        percentage: '0',
        value: '100',
      ),
      expect: () => [
        isA<ValueCorrectionLoading>(),
        errorWith(
          'O período entre as datas não pode ser superior a 10 anos exatos.',
        ),
      ],
      verify: (_) => repository.verifyNeverCalled(),
    );

    blocTest<ValueCorrectionCubit, ValueCorrectionState>(
      'rejeita datas anteriores ao início disponível do índice',
      build: createCubit,
      act: (cubit) => cubit.calculate(
        index: CorrectionIndex.ipcaE,
        initialDate: '12/1991',
        finalDate: '01/1992',
        percentage: '0',
        value: '100',
      ),
      expect: () => [
        isA<ValueCorrectionLoading>(),
        errorWith('O índice IPCA-E possui dados a partir de 01/1992.'),
      ],
      verify: (_) => repository.verifyNeverCalled(),
    );

    blocTest<ValueCorrectionCubit, ValueCorrectionState>(
      'mostra o erro de rede ao buscar a série',
      setUp: () => repository.fails(ServerErrorMessages.connectionError),
      build: createCubit,
      act: (cubit) => cubit.calculate(
        index: CorrectionIndex.ipca,
        initialDate: '01/2024',
        finalDate: '12/2024',
        percentage: '0',
        value: '100',
      ),
      expect: () => [
        isA<ValueCorrectionLoading>(),
        errorWith('Erro de conexão com o servidor'),
      ],
    );
  });

  group('ValueCorrectionCubit - exceções e respostas fora de ordem', () {
    final answer = SuccessResult<ErrorMessages, List<SeriesPoint>>(series);

    Future<void> calculateIpca(ValueCorrectionCubit cubit, String value) {
      return cubit.calculate(
        index: CorrectionIndex.ipca,
        initialDate: '01/2024',
        finalDate: '01/2024',
        percentage: '',
        value: value,
      );
    }

    blocTest<ValueCorrectionCubit, ValueCorrectionState>(
      'exceção ao buscar a série termina em erro, não em carregando',
      setUp: () => repository.throws(StateError('falha')),
      build: createCubit,
      act: (cubit) => calculateIpca(cubit, '100'),
      expect: () => [
        isA<ValueCorrectionLoading>(),
        errorWith(UnexpectedErrorMessages.defaultError.message),
      ],
      errors: () => [isA<StateError>()],
    );

    blocTest<ValueCorrectionCubit, ValueCorrectionState>(
      'exceção no caso de uso termina em erro, não em carregando',
      setUp: () {
        repository.returns(series);
        useCase.throws(StateError('falha'));
      },
      build: createCubit,
      act: (cubit) => calculateIpca(cubit, '100'),
      expect: () => [
        isA<ValueCorrectionLoading>(),
        errorWith(UnexpectedErrorMessages.defaultError.message),
      ],
      errors: () => [isA<StateError>()],
    );

    late List<Completer<SeriesResult>> pending;

    blocTest<ValueCorrectionCubit, ValueCorrectionState>(
      'a primeira chamada respondendo por último não sobrescreve a segunda',
      setUp: () {
        pending = repository.returnsPending();
        useCase.returnsParams();
      },
      build: createCubit,
      act: (cubit) async {
        final first = calculateIpca(cubit, '100');
        final second = calculateIpca(cubit, '200');

        pending[1].complete(answer);
        await second;
        pending[0].complete(answer);
        await first;
      },
      expect: () => [
        isA<ValueCorrectionLoading>(),
        isA<ValueCorrectionLoading>(),
        isA<ValueCorrectionCalculated>().having(
          (s) => s.result.originalValue,
          'originalValue',
          200,
        ),
      ],
    );

    blocTest<ValueCorrectionCubit, ValueCorrectionState>(
      'resposta que chega depois de limpar não mostra resultado',
      setUp: () {
        pending = repository.returnsPending();
        useCase.returnsParams();
      },
      build: createCubit,
      act: (cubit) async {
        final calculation = calculateIpca(cubit, '100');
        cubit.reset();
        pending.single.complete(answer);
        await calculation;
      },
      expect: () => [
        isA<ValueCorrectionLoading>(),
        isA<ValueCorrectionInitial>(),
      ],
    );

    blocTest<ValueCorrectionCubit, ValueCorrectionState>(
      'período ilegível usa a mensagem do ValueCorrectionValidationMessage',
      build: createCubit,
      act: (cubit) => cubit.calculate(
        index: CorrectionIndex.ipca,
        initialDate: '13/2024',
        finalDate: '01/2025',
        percentage: '',
        value: '100',
      ),
      expect: () => [
        isA<ValueCorrectionLoading>(),
        errorWith(ValueCorrectionValidationMessage.invalidPeriodInput.message),
      ],
    );
  });
}
