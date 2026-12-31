// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:async';
import 'dart:io';

import 'package:flutter_archive/flutter_archive.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../util/common.dart';

class _Zipper extends ChangeNotifier {
  _Zipper(this.zipFile);

  var progress = 0.0;
  var isArchiving = false;
  var isArchived = false;
  var isSaving = false;
  var isSharing = false;
  var isCanceled = false;
  var zipSize = 0;
  var lastErr = '';
  final File zipFile;

  Future<void> archive() async {
    isArchiving = true;
    progress = 0;
    isArchived = false;
    lastErr = '';
    notifyListeners();
    var lastUpdatedSizeTimestamp = DateTime.now();
    try {
      var sourceDir = Directory(await rootDir());
      if(await zipFile.exists())
        await zipFile.delete();
      progress = 0;
      zipSize = 0;
      notifyListeners();
      await ZipFile.createFromDirectory(
        sourceDir: sourceDir,
        zipFile: zipFile,
        recurseSubDirs: true,
        includeBaseDirectory: true,
        onZipping: (filePath, isDirectory, progressValue) {
          progress = progressValue / 100.0;
          try {
            var now = DateTime.now();
            if(now.difference(lastUpdatedSizeTimestamp) > const Duration(seconds: 1)) {
              zipSize = zipFile.lengthSync();
              lastUpdatedSizeTimestamp = now;
            }
          } catch(_) {
          }
          notifyListeners();
          if(isCanceled)
            return ZipFileOperation.cancel;
          return ZipFileOperation.includeItem;
        },
      );
      progress = 1;
      isArchived = true;
      zipSize = await zipFile.length();
    } catch(e) {
      lastErr = e.toString();
    } finally {
      isArchiving = false;
      notifyListeners();
    }
  }

  Future<void> save() async {
    isSaving = true;
    lastErr = '';
    notifyListeners();
    try {
      var result = await FlutterFileDialog.saveFile(params: SaveFileDialogParams(
        sourceFilePath: zipFile.path,
        fileName: 'kartinki.zip',
      ));
      if(result == null)
        throw Exception('Saving was canceled');
    } catch(e) {
      lastErr = e.toString();
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<void> share() async {
    isSharing = true;
    lastErr = '';
    notifyListeners();
    try {
      var file = XFile(zipFile.path);
      await SharePlus.instance.share(ShareParams(
        files: [file]
      ));
    } catch(e) {
      lastErr = e.toString();
    } finally {
      isSharing = false;
      notifyListeners();
    }
  }

  String get status {
    if(isArchiving)
      return 'creating archive';
    if(isArchived)
      return 'archive created';
    if(isSaving)
      return 'saving';
    if(isSharing)
      return 'sharing';
    return 'N/A';
  }

  bool get canSaveOrShare {
    return !isArchiving && isArchived && !isSaving && !isSharing;
  }
}

class _Alert extends StatelessWidget {
  const _Alert({
    required this.zipper,
  }): super();

  final _Zipper zipper;

  @override
  Widget build(context) {
    return AlertDialog(
      title: const Text('Export'),
      content: ListenableBuilder(
        listenable: zipper,
        builder: (context, child) {
          var status = zipper.status.replaceAll(' ', '\n');
          if(zipper.isArchived || zipper.isArchiving)
            status += '\n${fileSizeToString(zipper.zipSize)}';
          return Column(
            mainAxisSize: .min,
            crossAxisAlignment: .center,
            children: [
              SizedBox(
                width: 100,
                height: 100,
                child: Stack(
                  fit: .expand,
                  children: [
                    CircularProgressIndicator(
                      value: zipper.progress,
                    ),
                    Center(
                      child: Text(
                        status,
                        textAlign: .center,
                      ),
                    ),
                  ],
                ),
              ),
              if(zipper.lastErr.isNotEmpty)
                Text(zipper.lastErr, textAlign: .left),
            ],
          );
        }
      ),
      actions: [
        TextButton(
          onPressed: () {
            zipper.isCanceled = true;
            Navigator.of(context).pop();
          },
          child: const Text('Cancel')
        ),
        ListenableBuilder(
          listenable: zipper,
          builder: (context, child) {
            return TextButton(
              onPressed: zipper.canSaveOrShare
                ? () async {
                  await zipper.save();
                  Navigator.of(context).pop();
                }
                : null,
              child: const Text('Save')
            );
          }),
        ListenableBuilder(
          listenable: zipper,
          builder: (context, child) {
            return TextButton(
              onPressed: zipper.canSaveOrShare
                ? () async {
                  await zipper.share();
                  Navigator.of(context).pop();
                }
                : null,
              child: const Text('Share'),
            );
          },
        ),
      ],
    );
  }
}

Future<void> showExportDialog(BuildContext context) async {
  var zipDir = await getTemporaryDirectory();
  var zipDirPath = '${zipDir.path}/export';
  zipDir = Directory(zipDirPath);
  try {
    await zipDir.delete(recursive: true);
  } catch(_) {
  }
  await zipDir.create(recursive: true);
  var zipFilename = 'kartinki-${DateFormat('yyyyMMdd-HHmmss').format(.now())}.zip';
  var zipPath = '$zipDirPath/$zipFilename';
  var zipFile = File(zipPath);
  var zipper = _Zipper(zipFile);
  zipper.archive();
  await showDialog(
    context: context,
    builder: (BuildContext context) {
      return StatefulBuilder(
        builder: (context, setState) {
          return _Alert(zipper: zipper);
        }
      );
    }
  );
  zipper.isCanceled = true;
  while(zipper.isArchiving || zipper.isSaving || zipper.isSharing)
    await Future.delayed(const Duration(milliseconds: 100));
  try {
    if(await zipFile.exists())
      await zipFile.delete();
  } catch(_) {
  }
}
