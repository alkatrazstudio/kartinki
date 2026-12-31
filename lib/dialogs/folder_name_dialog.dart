// SPDX-License-Identifier: AGPL-3.0-only

import 'package:material_ui/material_ui.dart';

import '../extensions/exception.dart';
import '../files/folder.dart';

Future<String?> showFolderNameDialog({
  required BuildContext context,
  required String title,
  required String text,
  String name = '',
}) async {
  var isRename = name.isNotEmpty;
  Future? validationFuture;
  var errorNotifier = ValueNotifier<String?>(null);
  var nameNotifier = ValueNotifier<String?>(name);
  var notifier = Listenable.merge([errorNotifier, nameNotifier]);

  var textController = TextEditingController();
  textController.text = name;
  return (await showDialog<String>(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: Text(title),
        content: ValueListenableBuilder(
          valueListenable: errorNotifier,
          builder: (context, error, child) {
            return Column(
              mainAxisSize: .min,
              crossAxisAlignment: .start,
              children: [
                TextField(
                  controller: textController,
                  autofocus: true,
                  onChanged: (newName) {
                    nameNotifier.value = newName;
                    var future = isRename
                        ? Folder.validateCanRename(newName, name)
                        : Folder.validateCanCreateName(newName);
                    future.then((x) {
                      if(validationFuture == future)
                        errorNotifier.value = null;
                    }).catchError((e) {
                      if(validationFuture != future)
                        return;
                      if(e is Exception)
                        errorNotifier.value = e.message;
                      else
                        errorNotifier.value = 'Error';
                    });
                    validationFuture = future;
                  },
                  decoration: InputDecoration(
                    labelText: text,
                    errorText: error
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(null),
            child: const Text('No'),
          ),
          ListenableBuilder(
            listenable: notifier,
            builder: (context, child) {
              return TextButton(
                onPressed: nameNotifier.value!.isEmpty || errorNotifier.value != null
                  ? null
                  : () => Navigator.of(context).pop(textController.text),
                child: const Text('Yes'),
              );
            },
          ),
        ],
      );
    }
  ));
}
