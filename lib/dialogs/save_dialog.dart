// SPDX-License-Identifier: AGPL-3.0-only

import 'package:collection/collection.dart';
import 'package:file_saver/file_saver.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as path;
import 'package:share_plus/share_plus.dart';

import '../dialogs/pick_choice_dialog.dart';
import '../files/img.dart';
import '../util/channel.dart';
import '../util/common.dart';
import '../widgets/main_menu.dart';

Future<void> showSaveDialog(BuildContext context, Img img) async {
  await pickChoiceDialog(context, '', [
    MainMenuItem(
      const Text('Save to Gallery'),
      Icons.image,
      (context) => _saveToGallery(img),
    ),
    MainMenuItem(
      const Text('Save to Downloads'),
      Icons.download,
      (context) => _saveToDownloads(img),
    ),
    MainMenuItem(
      const Text('Save...'),
      Icons.save,
      (context) => _saveToCustom(img),
    ),
    MainMenuItem(
      const Text('Share'),
      Icons.share,
      (context) => _share(img),
    ),
    MainMenuItem(
      const Text('Copy to clipboard'),
      Icons.copy,
      (context) => _copy(img),
    )
  ]);
}

Future<void> _saveToGallery(Img img) async {
  var name = path.basenameWithoutExtension(img.filename);
  var ext = extensionFromFilename(img.filename);
  var mimeTypeStr = lookupMimeType(img.filename);
  var mimeType = MimeType.values.firstWhereOrNull((m) => m.type == mimeTypeStr) ?? MimeType.custom;
  var fullPath = await img.fullPath();
  await FileSaver.instance.saveToGallery(
    name: name,
    mimeType: mimeType,
    filePath: fullPath,
    fileExtension: ext,
  );
}

Future<void> _saveToDownloads(Img img) async {
  var name = path.basenameWithoutExtension(img.filename);
  var ext = extensionFromFilename(img.filename);
  var mimeTypeStr = lookupMimeType(img.filename);
  var mimeType = MimeType.values.firstWhereOrNull((m) => m.type == mimeTypeStr) ?? MimeType.custom;
  var fullPath = await img.fullPath();
  await FileSaver.instance.saveToDownloads(
      name: name,
      mimeType: mimeType,
      filePath: fullPath,
      fileExtension: ext,
  );
}

Future<void> _saveToCustom(Img img) async {
  var name = path.basenameWithoutExtension(img.filename);
  var ext = extensionFromFilename(img.filename);
  var mimeTypeStr = lookupMimeType(img.filename);
  var mimeType = MimeType.values.firstWhereOrNull((m) => m.type == mimeTypeStr) ?? MimeType.custom;
  var fullPath = await img.fullPath();
  await FileSaver.instance.saveAs(
    name: name,
    filePath: fullPath,
    mimeType: mimeType,
    fileExtension: ext,
  );
}

Future<void> _share(Img img) async {
  var bytes = await img.fetchBytes();
  var name = path.basename(img.filename);
  var mimeType = lookupMimeType(img.filename);
  var file = XFile.fromData(bytes, mimeType: mimeType, name: name);
  await SharePlus.instance.share(ShareParams(
    files: [file],
    fileNameOverrides: [name],
  ));
}

Future<void> _copy(Img img) async {
  var filename = await img.fullPath();
  await Channel.copyFileToClipboard(filename);
}
