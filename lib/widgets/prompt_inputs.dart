// SPDX-License-Identifier: AGPL-3.0-only

import 'package:material_ui/material_ui.dart';

import '../widgets/prompt_input.dart';

class PromptInputs extends StatelessWidget {
  const PromptInputs({
    required this.promptController,
    required this.negativePromptController,
    required this.onSubmitted,
  });

  final TextEditingController promptController;
  final TextEditingController negativePromptController;
  final VoidCallback onSubmitted;

  @override
  Widget build(context) {
    return Column(
      children: [
        PromptInput(
          controller: promptController,
          hintText: 'prompt',
          onSubmitted: onSubmitted,
        ),
        PromptInput(
          controller: negativePromptController,
          hintText: 'negative prompt',
          color: Colors.red.shade200,
          onSubmitted: onSubmitted,
        ),
      ],
    );
  }
}
