import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:real_calc/core/services/result_sharer.dart';
import 'package:real_calc/core/themes/calculator_palette.dart';
import 'package:real_calc/core/themes/spacing.dart';
import 'package:real_calc/core/widgets/bottom_action_bar.dart';
import 'package:real_calc/core/widgets/calculator_band/band_statement.dart';
import 'package:real_calc/core/widgets/calculator_band/calculator_band.dart';
import 'package:real_calc/core/widgets/field_list/field_list.dart';
import 'package:real_calc/core/widgets/field_list/field_row.dart';
import 'package:real_calc/core/widgets/form_notice.dart';
import 'package:real_calc/core/widgets/help_sheet/help_sheet.dart';
import 'package:real_calc/core/widgets/result_details/result_details.dart';
import 'package:real_calc/core/widgets/result_details/result_summary.dart';

import '../../domain/entities/financial_calculation.dart';
import '../../domain/enum/financial_calculation_target.dart';
import '../cubit/forms/financing_form_cubit.dart';
import '../cubit/forms/financing_form_state.dart';
import '../utils/share_texts.dart';

class CalculatorFieldConfig {
  final FinancialCalculationTarget target;
  final String label;
  final String hint;
  final TextInputType keyboardType;
  final List<TextInputFormatter> formatters;
  final String? prefix;
  final String? unit;
  final String? secondLine;

  const CalculatorFieldConfig({
    required this.target,
    required this.label,
    required this.hint,
    required this.keyboardType,
    required this.formatters,
    this.prefix,
    this.unit,
    this.secondLine,
  });
}

typedef StatementBuilder =
    BandStatement Function({
      required Set<FinancialCalculationTarget> emptyFields,
      required FinancialCalculation values,
      FinancialCalculationTarget? calculatedField,
    });

class CalculatorFormView extends StatefulWidget {
  final CalculatorKind kind;
  final String title;
  final List<CalculatorFieldConfig> fields;
  final StatementBuilder statement;
  final String Function(Set<FinancialCalculationTarget>) missingMessage;
  final ResultSummary Function(FinancialCalculation) summary;
  final ValueChanged<FinancialCalculation> onCalculate;
  final ShareTextBuilder shareText;
  final ResultSharer sharer;
  final String? errorMessage;

  const CalculatorFormView({
    super.key,
    required this.kind,
    required this.title,
    required this.fields,
    required this.statement,
    required this.missingMessage,
    required this.summary,
    required this.onCalculate,
    required this.shareText,
    required this.sharer,
    this.errorMessage,
  });

  @override
  State<CalculatorFormView> createState() {
    return _CalculatorFormViewState();
  }
}

/// Dono dos `TextEditingController`: repassa cada edição ao
/// [FinancingFormCubit] e copia para os campos o texto que o estado trouxer
/// (resultado do cálculo, limpar, desfazer).
class _CalculatorFormViewState extends State<CalculatorFormView> {
  late final FinancingFormCubit _formCubit;
  late final Map<FinancialCalculationTarget, TextEditingController>
  _controllers;

  @override
  void initState() {
    super.initState();
    _formCubit = context.read<FinancingFormCubit>();
    _controllers = {
      for (final field in FinancialCalculationTarget.values)
        field: TextEditingController(text: _formCubit.state.textOf(field)),
    };
    for (final MapEntry(key: field, value: controller)
        in _controllers.entries) {
      controller.addListener(() => _formCubit.changed(field, controller.text));
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _syncControllers(BuildContext context, FinancingFormState state) {
    for (final MapEntry(key: field, value: controller)
        in _controllers.entries) {
      final text = state.textOf(field);
      if (controller.text != text) controller.text = text;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<FinancingFormCubit, FinancingFormState>(
      listener: _syncControllers,
      child: _buildView(context),
    );
  }

  Widget _buildView(BuildContext context) {
    final formCubit = context.watch<FinancingFormCubit>();
    final formState = formCubit.state;

    final emptyFields = formState.emptyFields;
    final calculatedField = formState.calculatedField;
    final values = formState.financing;
    final filled =
        FinancialCalculationTarget.values.length - emptyFields.length;

    void calculate() {
      if (formCubit.state.canCalculate) {
        widget.onCalculate(formCubit.state.financing);
      }
    }

    void clear() {
      final snapshot = formCubit.state.texts;
      final previouslyCalculated = formCubit.state.calculatedField;
      FocusScope.of(context).unfocus();
      formCubit.clear();
      showFieldsClearedSnackBar(
        context,
        onUndo: () {
          for (final MapEntry(key: field, value: text) in snapshot.entries) {
            if (field != previouslyCalculated) formCubit.changed(field, text);
          }
          if (previouslyCalculated != null) calculate();
        },
      );
    }

    return Scaffold(
      body: Column(
        children: [
          CalculatorBand(
            title: widget.title,
            statement: widget.statement(
              emptyFields: emptyFields,
              values: values,
              calculatedField: calculatedField,
            ),
            onHelp: () => showHelpSheet(context, widget.kind),
            onClear: clear,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.sm,
                AppSpacing.screen,
                AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FieldList(
                    children: [
                      for (final field in widget.fields)
                        FieldRow(
                          key: ValueKey(field.target),
                          label: field.label,
                          controller: _controllers[field.target]!,
                          state: formState.stateOf(field.target),
                          prefix: field.prefix,
                          unit: field.unit,
                          secondLine: field.secondLine,
                          hint: field.hint,
                          keyboardType: field.keyboardType,
                          inputFormatters: field.formatters,
                          onCalculate: calculate,
                        ),
                    ],
                  ),
                  if (widget.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: FormNotice(
                        title: 'Não foi possível calcular',
                        message: widget.errorMessage!,
                        isError: true,
                      ),
                    )
                  else if (filled > 0 && filled < 3)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: FormNotice(
                        title: 'Faltam dados para calcular',
                        message: widget.missingMessage(emptyFields),
                      ),
                    ),
                  if (calculatedField != null)
                    ResultDetails(summary: widget.summary(values)),
                ],
              ),
            ),
          ),
          BottomActionBar(
            primaryLabel: 'Calcular',
            onPrimary: formState.canCalculate ? calculate : null,
            onShare: calculatedField == null
                ? null
                : (origin) => widget.sharer.share(
                    widget.shareText(values, calculatedField),
                    origin: origin,
                  ),
          ),
        ],
      ),
    );
  }
}
