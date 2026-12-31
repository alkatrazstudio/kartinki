// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/legacy.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

final appKey = GlobalKey();

Future<String> rootDir() async {
  var docDir = await getApplicationDocumentsDirectory();
  var rootDir = '${docDir.path}/root';
  return rootDir;
}

Future<void> popupMsg(BuildContext context, String text) async {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(text),
    ),
  );
}

(String, Uint8List?) dataUriToExtAndBytes(String dataUri) {
  if(!dataUri.startsWith('data:'))
    return ('', null);
  var commaPos = dataUri.indexOf(',');
  if(commaPos < 0)
    return ('', null);
  var semicolonPos = dataUri.indexOf(';');
  if(semicolonPos < 0)
    return ('', null);
  var base64 = dataUri.substring(commaPos + 1);
  var bin = base64Decode(base64);
  var mime = dataUri.substring(5, semicolonPos);
  var ext = extensionFromMime(mime) ?? 'bin';
  return (ext, bin);
}

StateProvider<T> stateProviderFromNotifier<T>(ValueNotifier<T> listenable) {
  late StateProvider<T> provider;
  provider = StateProvider((ref) {
    listenable.addListener(() {
      ref.read(provider.notifier).state = listenable.value;
    });
    return listenable.value;
  });
  return provider;
}

Future<T?> openPage<T>(BuildContext context, Widget page) async {
  FocusManager.instance.primaryFocus?.unfocus();
  var result = await Navigator.push<T>(
    context,
    MaterialPageRoute(builder: (context) => page),
  );
  return result;
}

String extensionFromFilename(String filename) {
  var ext = path.extension(filename);
  if(ext.startsWith('.'))
    ext = ext.substring(1);
  return ext;
}

String fileSizeToString(int size) {
  if(size < 1000)
    return '$size B';
  String suffix;
  var b = size / 1000.0;
  if(b < 1000) {
    suffix = 'KB';
  } else {
    b = b / 1000;
    if(b < 1000) {
      suffix = 'MB';
    } else {
      b = b / 1000;
      suffix = 'GB';
    }
  }
  var s = '${b.toStringAsFixed(1)} $suffix';
  return s;
}
