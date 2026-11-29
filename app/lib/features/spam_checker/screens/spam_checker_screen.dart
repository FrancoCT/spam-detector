import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_brand_header.dart';
import '../controllers/spam_checker_controller.dart';
import '../widgets/analysis_result_card.dart';
import '../widgets/spam_checker_card.dart';

/// Pantalla principal del verificador de correos sospechosos.
///
/// Mantiene un diseño limpio idéntico al boceto inicial y muestra debajo
/// el resultado del análisis o los errores solo cuando existen.
class SpamCheckerScreen extends StatefulWidget {
  const SpamCheckerScreen({
    super.key,
    required this.controller,
    this.initialEmailText,
  });

  final SpamCheckerController controller;

  /// Texto opcional precargado (preparado para integración futura con
  /// correos compartidos desde Gmail u otras apps).
  final String? initialEmailText;

  @override
  State<SpamCheckerScreen> createState() => _SpamCheckerScreenState();
}

class _SpamCheckerScreenState extends State<SpamCheckerScreen> {
  late final TextEditingController _emailTextController;

  @override
  void initState() {
    super.initState();
    _emailTextController = TextEditingController(
      text: widget.initialEmailText ?? '',
    );
  }

  @override
  void dispose() {
    _emailTextController.dispose();
    super.dispose();
  }

  void _handleAnalyze() {
    FocusScope.of(context).unfocus();
    widget.controller.analyzeEmail(_emailTextController.text);
  }

  void _handleClearAll() {
    _emailTextController.clear();
    widget.controller.reset();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.maxContentWidth,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.lg,
              ),
              child: ListenableBuilder(
                listenable: widget.controller,
                builder: (BuildContext context, Widget? _) {
                  final controller = widget.controller;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const AppBrandHeader(),
                      const SizedBox(height: AppSpacing.xl),
                      SpamCheckerCard(
                        textController: _emailTextController,
                        isLoading: controller.isLoading,
                        errorText: controller.validationError,
                        onTextChanged: (_) => controller.clearValidationError(),
                        onAnalyze: _handleAnalyze,
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: _buildFeedbackSection(controller),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeedbackSection(SpamCheckerController controller) {
    if (controller.status == SpamCheckStatus.success &&
        controller.result != null) {
      return Padding(
        key: const ValueKey<String>('result_card'),
        padding: const EdgeInsets.only(top: AppSpacing.lg),
        child: AnalysisResultCard(
          result: controller.result,
          onClear: _handleClearAll,
        ),
      );
    }

    if (controller.status == SpamCheckStatus.error &&
        controller.errorMessage != null) {
      return Padding(
        key: const ValueKey<String>('error_card'),
        padding: const EdgeInsets.only(top: AppSpacing.lg),
        child: AnalysisResultCard(
          errorMessage: controller.errorMessage,
          onClear: controller.reset,
        ),
      );
    }

    return const SizedBox.shrink(key: ValueKey<String>('empty_feedback'));
  }
}
