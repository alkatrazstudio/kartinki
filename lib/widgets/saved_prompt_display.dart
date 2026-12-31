// SPDX-License-Identifier: AGPL-3.0-only

import 'package:material_ui/material_ui.dart';

class SavedPromptDisplay extends StatelessWidget {
  const SavedPromptDisplay({
    required this.prompt,
    required this.negativePrompt,
  });

  final String prompt;
  final String negativePrompt;

  static const fontSize = 14.0;
  static const lineHeight = 1.1;

  @override
  Widget build(context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 65),
      width: .infinity,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: .start,
          children: [
            SelectionArea(
              child: Text(
                prompt,
                style: const TextStyle(
                  fontSize: fontSize,
                  height: lineHeight,
                ),
              ),
            ),
            SelectionArea(
              child: Text(
                negativePrompt,
                style: TextStyle(
                  fontSize: fontSize,
                  height: lineHeight,
                  color: Colors.red.shade200,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
