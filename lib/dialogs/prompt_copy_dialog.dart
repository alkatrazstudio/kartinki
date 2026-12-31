// SPDX-License-Identifier: AGPL-3.0-only

import 'package:material_ui/material_ui.dart';

enum PromptImagesCopyMethod {
  none,
  replace,
  add,
}

class PromptCopyOptions {
  var prompt = true;
  var negativePrompt = true;
  var images = PromptImagesCopyMethod.replace;

  bool isAnySelected() {
    return prompt || negativePrompt || images != .none;
  }
}

Future<PromptCopyOptions?> showPromptCopyDialog({
  required BuildContext context,
}) async {
  var options = PromptCopyOptions();
  return (await showDialog<PromptCopyOptions>(
    context: context,
    builder: (BuildContext context) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Copy'),
            content: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .start,
              children: [
                CheckboxListTile(
                  title: const Text('Prompt'),
                  value: options.prompt,
                  onChanged: (value) {
                    setState(() {
                      options.prompt = value ?? false;
                    });
                  },
                ),
                CheckboxListTile(
                  title: const Text('Negative prompt'),
                  value: options.negativePrompt,
                  onChanged: (value) {
                    setState(() {
                      options.negativePrompt = value ?? false;
                    });
                  },
                ),
                ListTile(
                  title: DropdownButton(
                    value: options.images,
                    items: const [
                      DropdownMenuItem(value: PromptImagesCopyMethod.none, child: Text('Do not copy images')),
                      DropdownMenuItem(value: PromptImagesCopyMethod.replace, child: Text('Replace images')),
                      DropdownMenuItem(value: PromptImagesCopyMethod.add, child: Text('Add images')),
                    ],
                    onChanged: (value) {
                      setState(() {
                        options.images = value ?? PromptImagesCopyMethod.replace;
                      });
                    },
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(null),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: options.isAnySelected()
                  ? () => Navigator.of(context).pop(options)
                  : null,
                child: const Text('Copy'),
              ),
            ],
          );
        },
      );
    })
  );
}
