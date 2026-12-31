// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:convert';
import 'dart:typed_data';

import 'package:json_annotation/json_annotation.dart';

import '../../util/common.dart';
import '../base_api.dart';

part 'generate_text_2_image.g.dart';

// https://github.com/mcmonkeyprojects/SwarmUI/blob/master/docs/APIRoutes/T2IAPI.md#websocket-route-apigeneratetext2imagews

sealed class GenFrame {}

@JsonSerializable(fieldRename: .snake, createToJson: false)
class GenFrameProgress extends GenFrame {
  var overallPercent = 0.0;
  var currentPercent = 0.0;
  String? preview;

  static GenFrameProgress fromJson(Map<String, dynamic> json) => _$GenFrameProgressFromJson(json);

  Uint8List? get previewBytes {
    if(preview == null)
      return null;
    var (_, bytes) = dataUriToExtAndBytes(preview!);
    return bytes;
  }
}

class GenFrameImage extends GenFrame {
  GenFrameImage({
    required this.image,
    required this.metadata,
  });

  final String image;
  final Map<String, dynamic>? metadata;
}

mixin ApiMethodGenerateText2Image on BaseApi {
  Stream<GenFrame> generateText2Image(Map<String, dynamic> params) async* {
    params = {...params}; // to not modify the original params
    params['images'] = 1;
    var stream = wsCall('GenerateText2ImageWS', params);
    await for(var json in stream) {
      if(json.containsKey('gen_progress')) {
        json = json['gen_progress'] as Map<String, dynamic>;
        var frame = GenFrameProgress.fromJson(json);
        yield frame;
      } else if(json.containsKey('image')) {
        var image = json['image'] as String;
        Map<String, dynamic>? metadata;
        try {
          metadata = jsonDecode(json['metadata'] as String) as Map<String, dynamic>;
        } catch(_) {
          // metadata is optional
        }
        var frame = GenFrameImage(image: image, metadata: metadata);
        yield frame;
      }
    }
  }
}
