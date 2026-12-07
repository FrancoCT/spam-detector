import 'package:flutter/material.dart';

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
      minLines: 6,
      maxLines: 9,
      keyboardType: TextInputType.multiline,
      textInputAction: TextInputAction.newline,
      textAlignVertical: TextAlignVertical.top,
      style: TextStyle(
        fontSize: 14.5,
        height: 1.45,
        color: Theme.of(context).colorScheme.onSurface,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        errorText: errorText,
        alignLabelWithHint: true,
      ),
    );
  }
}
