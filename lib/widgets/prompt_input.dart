// SPDX-License-Identifier: AGPL-3.0-only

import 'package:material_ui/material_ui.dart';

class PromptInput extends StatelessWidget {
  const PromptInput({
    required this.controller,
    required this.hintText,
    this.color,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final String hintText;
  final Color? color;
  final VoidCallback onSubmitted;

  @override
  Widget build(context) {
    return TextField(
      controller: controller,
      minLines: 1,
      maxLines: 5,
      textInputAction: .send,
      autofocus: false,
      onSubmitted: (_) {
        onSubmitted();
      },
      decoration: InputDecoration(
        isDense: true,
        hintText: hintText,
        hintStyle: TextStyle(
          fontStyle: .italic,
          color: (color ?? Theme.of(context).hintColor).withAlpha(64)
        ),
      ),
      style: TextStyle(
        height: 1.25,
        color: color,
      ),
    );
  }
}
