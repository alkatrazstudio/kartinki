// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:io';

import 'package:flutter/foundation.dart';
import '../util/common.dart';

class DirSizeNotifier extends ValueNotifier<int> {
  DirSizeNotifier(
    this.getDirPath,
  ): super(0);

  Future<int>? _refreshFuture;
  Future<String> Function() getDirPath;

  Future<int> calcSize() async {
    var dirPath = await getDirPath();
    var dir = Directory(dirPath);
    if(!await dir.exists())
      return 0;
    var size = 0;
    await for (var entity in dir.list(recursive: true, followLinks: false)) {
      if(entity is File)
        size += await entity.length();
    }
    return size;
  }

  void refreshSize() {
    var thisFuture = calcSize();
    _refreshFuture = thisFuture;
    thisFuture.then((size) {
      if(thisFuture == _refreshFuture)
        value = size;
    });
  }

  String get sizeString => fileSizeToString(value);
}
