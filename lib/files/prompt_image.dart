// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hashlib/hashlib.dart';
import 'package:image/image.dart' as img_lib;
import 'package:uuid/uuid.dart';

import '../extensions/file.dart';
import '../util/common.dart';
import '../util/dir_size_notifier.dart';

part 'prompt_image.freezed.dart';
part 'prompt_image.g.dart';

@freezed
sealed class PromptImageResizeResult with _$PromptImageResizeResult {
  factory PromptImageResizeResult({
    required String toId,
    required int width,
    required int height,
  }) = _PromptImageResizeResult;

  factory PromptImageResizeResult.fromJson(Map<String, dynamic> json) => _$PromptImageResizeResultFromJson(json);
}

@JsonSerializable()
class PromptImage {
  static var cache = <String, PromptImage>{};
  static var resizeCache = <String, Future<List<PromptImageResizeResult>>>{};
  static var sizeNotifier = DirSizeNotifier(imagesDir);

  const PromptImage({
    required this.id,
    this._bytes,
    required this.width,
    required this.height,
    required this.mime
  });

  @JsonKey(includeFromJson: false, includeToJson: false)
  final Uint8List? _bytes;

  final String id;
  final int width;
  final int height;
  final String mime;

  static String newId() {
    return const Uuid().v7();
  }

  static String idFromBytes(Uint8List bytes) {
    var hash = ripemd128.convert(bytes).bytes;
    var id = Uuid.unparse(hash);
    return id;
  }

  Future<Uint8List> getBytes() async {
    if(_bytes != null)
      return _bytes;
    var existing = await byId(id);
    if(existing == null)
      throw Exception('Image not found: $id');
    return existing.getBytes();
  }

  static (img_lib.DecodeInfo, String) _loadInfo(Uint8List bytes, {String? mime}) {
    img_lib.DecodeInfo? img;
    switch(mime) {
      case 'image/jpeg':
        img = img_lib.JpegDecoder().startDecode(bytes);
        break;
      case 'image/png':
        img = img_lib.PngDecoder().startDecode(bytes);
        break;
      case 'image/gif':
        img = img_lib.GifDecoder().startDecode(bytes);
        break;
      case 'image/bmp':
        img = img_lib.BmpDecoder().startDecode(bytes);
        break;
      case 'image/webp':
        img = img_lib.WebPDecoder().startDecode(bytes);
        break;

      default:
        var decoder = img_lib.findDecoderForData(bytes);
        if(decoder is img_lib.JpegDecoder)
          mime = 'image/jpeg';
        else if(decoder is img_lib.PngDecoder)
          mime = 'image/png';
        else if(decoder is img_lib.GifDecoder)
          mime = 'image/gif';
        else if(decoder is img_lib.BmpDecoder)
          mime = 'image/bmp';
        else if(decoder is img_lib.WebPDecoder)
          mime = 'image/webp';
        else
          throw Exception('Can\t detect image format.');
        img = decoder?.startDecode(bytes);
        mime = '';
    }
    if(img == null)
      throw Exception('Can\'t decode the image.');
    return (img, mime!);
  }

  static PromptImage fromBytes(Uint8List bytes, {String? id, String? mime}) {
    var (img, realMime) = _loadInfo(bytes, mime: mime);
    id ??= idFromBytes(bytes);
    var image = PromptImage(
      id: id,
      bytes: bytes,
      width: img.width,
      height: img.height,
      mime: realMime,
    );
    image.putToCache();
    return image;
  }

  Future<String> toDataUri() async {
    var bytes = await getBytes();
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  static String toDataUriCustom(Uint8List bytes, String mime) {
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  static (int, int) bestNewSize(int imgW, int imgH, int suggestedW, int suggestedH) {
    if(imgW <= 1 || imgH <= 1)
      throw Exception('Image size is too small or invalid.');
    if(suggestedW <= 1 || suggestedH <= 1)
      throw Exception('Suggested size is too small or invalid.');
    var targetArea = suggestedW * suggestedH;
    //var sourceArea = imgW * imgH;
    //if(sourceArea <= targetArea)
    //  return (imgW, imgH);
    var targetRatio = imgW / imgH;
    var newHeight = sqrt(targetArea / targetRatio);
    var newWidth = targetRatio * newHeight;
    var newSize = (newWidth.round(), newHeight.round());
    return newSize;
  }

  static Future<String> imagesDir() async {
    var root = await rootDir();
    return '$root/promptImages';
  }

  static Future<File> fileById(String id) async {
    var root = await imagesDir();
    var filename = '$root/$id';
    return File(filename);
  }

  static Future<File> resizeResultsFileById(String id) async {
    var root = await imagesDir();
    var filename = '$root/$id.resize.json';
    return File(filename);
  }

  Future<File> file() async {
    var result = await fileById(id);
    return result;
  }

  Future<void> save() async {
    var f = await file();
    if(await f.exists())
      return;
    await f.parent.create(recursive: true);
    await f.writeBytesAtomic(await getBytes());
  }

  static Future<PromptImage?> byId(String id) async {
    if(cache.containsKey(id))
      return cache[id];
    var file = await fileById(id);
    try {
      if(!await file.exists())
        return null;
      var bin = await file.readAsBytes();
      var image = fromBytes(bin, id: id);
      return image;
    } catch(e) {
      return null;
    }
  }

  void putToCache() {
    if(_bytes == null)
      throw Exception('Cannot put not loaded image to the cache');
    cache[id] = this;
  }

  static Future<List<PromptImageResizeResult>> getResizeResults(String fromId) async {
    return resizeCache[fromId] ??= () async {
        List<PromptImageResizeResult> results;
        try {
          var file = await resizeResultsFileById(fromId);
          results = await file.readJsonArray(PromptImageResizeResult.fromJson);
        } catch(_) {
          results = [];
        }
        return results;
    }();
  }

  static Future<void> saveResizeResult(String fromId, PromptImageResizeResult resizeResult) async {
    var results = await getResizeResults(fromId);
    results.removeWhere((r) => r.width == resizeResult.width && r.height == resizeResult.height);
    results.add(resizeResult);
    try {
      var file = await resizeResultsFileById(fromId);
      await file.writeJsonAtomic(results);
    } catch(_) {
    }
  }

  Future<PromptImage> resize(int newWidth, int newHeight) async {
    if(width == newWidth && height == newHeight)
      return this;
    var resizeResults = await getResizeResults(id);
    for(var resizeResult in resizeResults) {
      if(resizeResult.width == newWidth && resizeResult.height == newHeight) {
        var resizedImg = await byId(resizeResult.toId);
        if(resizedImg != null)
          return resizedImg;
        break;
      }
    }
    var bytes = await getBytes();
    var cmd = img_lib.Command()
      ..decodeImage(bytes)
      ..copyResize(
        width: newWidth,
        height: newHeight,
        maintainAspect: true,
        interpolation: .cubic,
        backgroundColor: const img_lib.ConstColorRgb8(0, 0, 0)
      )
      ..encodeJpg(quality: 95);
    var resizedBytes = await cmd.getBytesThread();
    if(resizedBytes == null)
      throw Exception('Cannot resize the image');
    var image = fromBytes(resizedBytes, mime: 'image/jpeg');
    saveResizeResult(id, PromptImageResizeResult(
      toId: image.id,
      width: newWidth,
      height: newHeight,
    )); // no await
    image.save(); // no await
    return image;
  }

  static PromptImage fromJson(Map<String, dynamic> json) => _$PromptImageFromJson(json);
  Map<String, dynamic> toJson() => _$PromptImageToJson(this);
}
