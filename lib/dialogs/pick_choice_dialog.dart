// SPDX-License-Identifier: AGPL-3.0-only

import 'package:material_ui/material_ui.dart';
import 'package:pad5/pad5.dart';

import '../widgets/main_menu.dart';

Future<void> pickChoiceDialog(
  BuildContext context,
  String title,
  List<MainMenuItem> items,
) async {
  await showDialog<void>(
    context: context,
    builder: (BuildContext context) {
      return SimpleDialog(
        title: title.isEmpty ? null : Text(title),
        children: [
          for(var item in items)
            SimpleDialogOption(
              onPressed: () {
                item.onSelected(context);
                Navigator.pop(context);
              },
              child: Row(
                children: [
                  Icon(item.icon),
                  Pad.horizontalSpace,
                  item.title,
                ],
              ),
            ),
        ],
      );
    },
  );
}
