// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

extension FileExtension on File {
  static const maxRndInt = 1<<32;

  Future<void> writeJsonAtomic(dynamic object) async {
    var json = jsonEncode(object);
    var tmpFilename = '${Directory.systemTemp.path}/${uri.pathSegments.last}.${Random().nextInt(maxRndInt)}.tmp';
    var tmpFile = File(tmpFilename);
    await tmpFile.writeAsString(json);
    await tmpFile.rename(path);
  }

  Future<void> writeBytesAtomic(Uint8List bytes) async {
    var tmpFilename = '${Directory.systemTemp.path}/${uri.pathSegments.last}.${Random().nextInt(maxRndInt)}.tmp';
    var tmpFile = File(tmpFilename);
    await tmpFile.writeAsBytes(bytes);
    await tmpFile.rename(path);
  }

  Future<List<T>> readJsonArray<T>(T Function(Map<String, dynamic> jsonItem) fromJson) async {
    try {
      if(!await exists())
        return [];
      var json = await readAsString();
      var jsonList = jsonDecode(json) as List<dynamic>;
      var items = <T>[];
      for(var jsonItem in jsonList) {
        try {
          var item = fromJson(jsonItem as Map<String, dynamic>);
          items.add(item);
        } catch(_) {
        }
      }
      return items;
    } catch(_) {
      return [];
    }
  }
}
