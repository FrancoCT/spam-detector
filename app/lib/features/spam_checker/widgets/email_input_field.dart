import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Campo de texto multilínea para pegar el contenido completo de un correo.
class EmailInputField extends StatelessWidget {
  const EmailInputField({
    super.key,
    required this.controller,
    this.enabled = true,
    this.errorText,
    this.onChanged,
    this.hintText = 'Pega aquí el texto completo del correo que recibiste...',
  });

  final TextEditingController controller;
  final bool enabled;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final String hintText;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      onChanged: onChanged,
      minLines: 7,
      maxLines: 10,
      keyboardType: TextInputType.multiline,
      textInputAction: TextInputAction.newline,
      textAlignVertical: TextAlignVertical.top,
      style: const TextStyle(
        fontSize: 15,
        height: 1.45,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        errorText: errorText,
        alignLabelWithHint: true,
      ),
    );
  }
}
