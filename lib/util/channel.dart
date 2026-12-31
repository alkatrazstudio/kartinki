// SPDX-License-Identifier: AGPL-3.0-only

import 'package:flutter/services.dart';

class Channel {
  static const platform = MethodChannel('kartinki.alkatrazstudio.net/channel');

  static Future<Uint8List> fetchFrame(String filename, double atSecs) async {
    final finalBytes = await platform.invokeMethod<Uint8List>('fetchFrame', {
      'filename': filename,
      'atSecs': atSecs,
    });
    if(finalBytes == null)
      throw Exception('Cannot fetch video frame');
    return finalBytes;
  }

  static Future<void> copyFileToClipboard(String filename) async {
    await platform.invokeMethod<void>('copyFileToClipboard', {
      'filename': filename,
    });
  }

  static Future<void> setFlagSecure(bool isSet) async {
    await platform.invokeMethod<void>('setFlagSecure', {
      'isSet': isSet,
    });
  }
}
