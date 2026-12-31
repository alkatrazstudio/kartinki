// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../util/cached.dart';
import '../util/common.dart';
import 'methods/list_t2i_params.dart';

abstract final class ApiParams {
  static const prompt = 'prompt';
  static const negativePrompt = 'negativeprompt';
  static const promptImages = 'promptimages';

  static const seed = 'seed';
  static const images = 'images';
  static const aspectRatio = 'aspectratio';

  static const model = 'model';
  static const width = 'width';
  static const height = 'height';
  static const steps = 'steps';
  static const cfgScale = 'cfgscale';
  static const doNotSave = 'donotsave';
  static const batchSize = 'batchsize';
  static const imageFormat = 'imageformat';

  static const loras = 'loras';
  static const loraWeights = 'loraweights';
  static const loraTextEncoderWeights = 'loratencweights';
  static const loraSectionConfinement = 'lorasectionconfinement';

  static const nonFolderParams = [
    prompt,
    negativePrompt,
    promptImages,
    images,
    aspectRatio,
    doNotSave,
    batchSize,
  ];

  static const hiddenFolderParams = [
    loras,
    loraWeights,
    loraTextEncoderWeights,
    loraSectionConfinement,
  ];

  static const requiredFolderParams = [
    model,
    width,
    height,
    steps,
    cfgScale,
  ];

  static final names = Cached(_loadNamesFromFile);

  static Future<File> _namesCacheFile() async {
    var rootPath = await rootDir();
    var filename = '$rootPath/apiParamNames.json';
    var file = File(filename);
    return file;
  }

  static Future<Map<String, dynamic>> _loadNamesFromFile() async {
    try {
      var file = await _namesCacheFile();
      var json = await file.readAsString();
      var names = jsonDecode(json) as Map<String, dynamic>? ?? {};
      return names;
    } catch(_) {
      return {};
    }
  }

  static Future<void> saveNames(Future<T2IParams> paramsFuture) async {
    var newNames = <String, String>{};
    var params = await paramsFuture;
    var curParams = await names.value;
    var needSave = false;
    for(var param in params.list) {
      newNames[param.id] = param.name;
      if(!curParams.containsKey(param.id))
        needSave = true;
    }
    if(needSave) {
      names.setValue(newNames);
      var file = await _namesCacheFile();
      var json = jsonEncode(newNames);
      await file.writeAsString(json);
    }
  }
}
