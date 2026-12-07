import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/controllers/theme_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_brand_header.dart';
import '../controllers/spam_checker_controller.dart';
import '../widgets/analysis_result_card.dart';
import '../widgets/spam_checker_card.dart';

/// Sección 1: Pantalla principal de ingreso y verificación de correos.
class SpamCheckerScreen extends StatefulWidget {
  const SpamCheckerScreen({
    super.key,
    required this.controller,
    this.themeController,
    this.initialEmailText,
    this.onOpenAnalysisTab,
  });

  final SpamCheckerController controller;
  final ThemeController? themeController;

  /// Texto opcional precargado (preparado para integración futura con Share Intent).
  final String? initialEmailText;

  /// Callback para saltar a la pestaña de gráficos y cálculo SVM.
  final VoidCallback? onOpenAnalysisTab;

  @override
  State<SpamCheckerScreen> createState() => _SpamCheckerScreenState();
}

class _SpamCheckerScreenState extends State<SpamCheckerScreen> {
  late final TextEditingController _emailTextController;
  late final ScrollController _scrollController;
  final GlobalKey _feedbackKey = GlobalKey();
  late SpamCheckStatus _lastStatus;

  @override
  void initState() {
    super.initState();
    _emailTextController = TextEditingController(
      text: widget.initialEmailText ?? '',
    );
    _scrollController = ScrollController();
    _lastStatus = widget.controller.status;
    widget.controller.addListener(_handleControllerUpdate);
  }

  @override
  void didUpdateWidget(covariant SpamCheckerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerUpdate);
      _lastStatus = widget.controller.status;
      widget.controller.addListener(_handleControllerUpdate);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerUpdate);
    _scrollController.dispose();
    _emailTextController.dispose();
    super.dispose();
  }

  void _handleControllerUpdate() {
    final nextStatus = widget.controller.status;
    final transitionedToFeedback =
        nextStatus != _lastStatus &&
        (nextStatus == SpamCheckStatus.success ||
            nextStatus == SpamCheckStatus.error);
    _lastStatus = nextStatus;

    if (transitionedToFeedback) {
      _scrollToResult();
    }
  }

  void _scrollToResult() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final feedbackContext = _feedbackKey.currentContext;
      if (feedbackContext != null) {
        Scrollable.ensureVisible(
          feedbackContext,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          alignment: 0.15,
        );
        return;
      }
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _handleAnalyze() {
    FocusScope.of(context).unfocus();
    widget.controller.analyzeEmail(_emailTextController.text);
  }

  void _handleClearAll() {
    _emailTextController.clear();
    widget.controller.reset();
    if (_scrollController.hasClients && _scrollController.offset > 0) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _handlePasteClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final pastedText = data?.text?.trim() ?? '';
    if (!mounted) return;
    if (pastedText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay texto disponible en el portapapeles.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    _emailTextController.text = pastedText;
    _emailTextController.selection = TextSelection.fromPosition(
      TextPosition(offset: pastedText.length),
    );
    widget.controller.clearValidationError();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
          ),
          child: ListenableBuilder(
            listenable: widget.controller,
            builder: (BuildContext context, Widget? _) {
              final controller = widget.controller;
              return SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  120,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    AppBrandHeader(
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (widget.themeController != null)
                            ListenableBuilder(
                              listenable: widget.themeController!,
                              builder: (BuildContext context, Widget? _) {
                                final isDark =
                                    widget.themeController!.isDarkMode;
                                return IconButton(
                                  onPressed:
                                      widget.themeController!.toggleTheme,
                                  tooltip: isDark
                                      ? 'Cambiar a modo claro'
                                      : 'Cambiar a modo oscuro',
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    isDark
                                        ? Icons.light_mode_rounded
                                        : Icons.dark_mode_rounded,
                                    size: 20,
                                  ),
                                );
                              },
                            ),
                          _ApiStatusDot(
                            isOnline: controller.isApiOnline,
                            isChecking: controller.isCheckingHealth,
                            onTap: controller.checkServerHealth,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    SpamCheckerCard(
                      textController: _emailTextController,
                      isLoading: controller.isLoading,
                      errorText: controller.validationError,
                      onTextChanged: (_) => controller.clearValidationError(),
                      onPasteClipboard: _handlePasteClipboard,
                      onClearText: _handleClearAll,
                      onAnalyze: _handleAnalyze,
                    ),
                    KeyedSubtree(
                      key: _feedbackKey,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 240),
                        child: _buildFeedbackSection(controller),
                      ),
                    ),
                  ],
                ),
              );
            },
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
          onInspectDetails: widget.onOpenAnalysisTab,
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

/// Indicador minimalista (solo punto verde/rojo) del estado de conexión con la API.
class _ApiStatusDot extends StatelessWidget {
  const _ApiStatusDot({
    required this.isOnline,
    required this.isChecking,
    required this.onTap,
  });

  final bool? isOnline;
  final bool isChecking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (String tooltip, Color color) = switch (isOnline) {
      true => ('API activa', AppColors.safeSuccess),
      false => ('API sin conexión', AppColors.spamDanger),
      null => ('Comprobando API', AppColors.textHint),
    };

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: isChecking ? null : onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: color.withValues(alpha: 0.4),
                  blurRadius: 6,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
