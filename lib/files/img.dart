// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path_lib;

import '../api/api_params.dart';
import '../extensions/file.dart';
import '../files/folder.dart';
import '../files/prompt_image.dart';
import '../util/cached.dart';
import '../util/channel.dart';
import '../widgets/img_video_player.dart';

part 'img.g.dart';

class PreviewWidthInfo {
  const PreviewWidthInfo({
    required this.countInRow,
    required this.pxSize,
    required this.size,
    required this.fullWidth,
  });

  static const minImgWidth = 75;

  final int countInRow;
  final int pxSize;
  final double size;
  final double fullWidth;

  static PreviewWidthInfo fromContext(BuildContext context) {
    var fullWidth = MediaQuery.sizeOf(context).width;
    var pad = MediaQuery.paddingOf(context).horizontal;
    var safeWidth = fullWidth - pad;
    var countInRow = safeWidth ~/ minImgWidth;
    var realImgWidth = safeWidth / countInRow;
    var pxRatio = MediaQuery.devicePixelRatioOf(context);
    var pxWidth = (realImgWidth * pxRatio).toInt();
    return PreviewWidthInfo(
      countInRow: countInRow,
      size: realImgWidth,
      pxSize: pxWidth,
      fullWidth: fullWidth,
    );
  }
}


@JsonSerializable()
class ImgMeta {
  const ImgMeta({
    required this.id,
    required this.hashId,
    required this.createdAt,
    required this.requestParams,
    required this.isVideo,
    this.responseMetadata,
    this.size = 0,
    this.elapsedMs = 0,
  });

  final String id;
  final String hashId;
  final DateTime createdAt;
  final Map<String, dynamic> requestParams;
  final Map<String, dynamic>? responseMetadata;
  final int size;
  final int elapsedMs;
  @JsonKey(defaultValue: false)
  final bool isVideo;

  static ImgMeta fromJson(Map<String, dynamic> json) {
    var meta = _$ImgMetaFromJson(json);
    if(meta.requestParams.containsKey(ApiParams.promptImages)) {
      var imagesJson = (meta.requestParams[ApiParams.promptImages] as List<dynamic>).cast<Map<String, dynamic>>();
      meta.requestParams[ApiParams.promptImages] = imagesJson.map((jsonImg) => PromptImage.fromJson(jsonImg)).toList();
    }
    return meta;
  }
  Map<String, dynamic> toJson() => _$ImgMetaToJson(this);
}

class Img {
  static const maxNameByteLen = 100; // 128 bytes (not chars) is the maximum filename length
  static final forbiddenNameCharsRx = RegExp(r'''[^\p{Letter}\p{Number}'"\$\-_,\(\)\[\]\{\}<>@!\?\|:_ ]''', unicode: true);
  static const metaExt = 'json';
  static const previewExt = 'webp';
  static const previewFormat = CompressFormat.webp;
  static const previewQuality = 10;
  static const videoPreviewTimeSecs = 1.0;

  Img({
    required this.index,
    required this.filename,
    required this.previewFilename,
    required this.folder,
    Uint8List? bytes,
    Future<Uint8List>? previewBytesFuture,
    ImgMeta? meta,
  }) {
    if(bytes == null)
      this.bytes = Cached<Uint8List>(fetchBytesNoVideo);
    else
      this.bytes = Cached<Uint8List>(() async => bytes);
    if(previewBytesFuture == null)
      previewBytes = Cached<Uint8List>(fetchPreviewBytes);
    else
      previewBytes = Cached<Uint8List>(() => previewBytesFuture);
    if(meta == null)
      this.meta = Cached<ImgMeta>(fetchMeta);
    else
      this.meta = Cached<ImgMeta>(() async => meta);
  }

  final int index;
  final String filename;
  final String? previewFilename;
  final Folder folder;
  late Cached<Uint8List> bytes;
  late Cached<Uint8List?> previewBytes;
  late Cached<ImgMeta> meta;
  final imgKey = GlobalKey();
  final previewImgKey = GlobalKey();

  Object get heroTag => this;

  Widget rawWidget({
    required Uint8List bytes,
    required bool withGlobalKey,
    required ImgMeta meta,
  }) {
    if(meta.isVideo)
      return Center(child: ImgVideoPlayer(img: this));
    return Image.memory(
      key: withGlobalKey ? imgKey : null,
      bytes,
      fit: .contain,
      filterQuality: .medium,
    );
  }

  Widget widget({bool withGlobalKey = false, bool withHero = true}) {
    return bytes.builder((bytes) {
      return meta.builder((meta) {
        if(withHero) {
          var img = Hero(
            tag: heroTag,
            child: rawWidget(
              bytes: bytes,
              withGlobalKey: withGlobalKey,
              meta: meta
            )
          );
          return img;
        } else {
          return rawWidget(
            bytes: bytes,
            withGlobalKey: withGlobalKey,
            meta: meta
          );
        }
      });
    });
  }

  Widget previewWidget({bool withGlobalKey = false}) {
    return previewBytes.builder((bytes) {
      if(bytes == null)
        return const SizedBox.shrink();
      var img = Image.memory(
        key: withGlobalKey ? previewImgKey : null,
        bytes,
        fit: .contain,
        filterQuality: .none,
      );
      return img;
    });
  }

  void unload() {
    bytes = Cached<Uint8List>(fetchBytesNoVideo);
    previewBytes = Cached<Uint8List>(fetchPreviewBytes);
    meta = Cached<ImgMeta>(fetchMeta);
  }

  static String normalizeName(String name) {
    name = name.replaceAll(forbiddenNameCharsRx, '').trim();
    while(utf8.encode(name).lengthInBytes > maxNameByteLen)
      name = name.substring(0, name.length - 1);
    return name.trim();
  }

  static Future<Img> create({
    required Folder folder,
    required int index,
    required String name,
    required String ext,
    required Uint8List bytes,
    required ImgMeta meta,
    required int previewMaxSize,
  }) async {
    name = normalizeName(name);
    var filename = name.isNotEmpty ? '$index-$name.$ext' : '$index.$ext';
    var previewDir_ = await folder.previewDirPath();
    var previewFilename = '$index.$previewExt';
    var fullPath = await fullPathByImgFilename(folder, filename);
    var saveFileFuture = File(fullPath).writeBytesAtomic(bytes);
    var previewBytesFuture = generatePreview(
      imgBytes: bytes,
      previewDir: previewDir_,
      previewFilename: previewFilename,
      maxSize: previewMaxSize,
      meta: meta,
      saveFileFuture: saveFileFuture,
      imgFullPath: fullPath
    );
    var img = Img(
      index: index,
      filename: filename,
      previewFilename: previewFilename,
      folder: folder,
      bytes: meta.isVideo ? .fromList([]) : bytes,
      previewBytesFuture: previewBytesFuture,
      meta: meta
    );
    if(meta.isVideo)
      await saveFileFuture;
    var saveMetaFuture = saveMeta(meta, folder, filename); // no need to await, because we already set the meta in the cache
    (saveFileFuture, previewBytesFuture, saveMetaFuture).wait.whenComplete(() {
      folder.sizeNotifier.refreshSize();
    });
    return img;
  }

  static Future<String> fullPathByImgFilename(Folder folder, String imgFilename) async {
    var folderDir = await folder.dirPath();
    var imgPath = '$folderDir/$imgFilename';
    return imgPath;
  }

  Future<String> fullPath() async {
    var imgPath = await fullPathByImgFilename(folder, filename);
    return imgPath;
  }

  Future<String?> fullPreviewPath() async {
    if(previewFilename == null)
      return null;
    var folderDir = await folder.previewDirPath();
    var imgPath = '$folderDir/$previewFilename';
    return imgPath;
  }

  static Future<String> fullMetaPathByImgFilename(Folder folder, String imgFilename) async {
    var fullImgPath = await fullPathByImgFilename(folder, imgFilename);
    var ext = path_lib.extension(imgFilename);
    var metaPath = '${fullImgPath.substring(0, fullImgPath.length - ext.length)}.$metaExt';
    return metaPath;
  }

  Future<String> fullMetaPath() async {
    var metaPath = await fullMetaPathByImgFilename(folder, filename);
    return metaPath;
  }

  Future<Uint8List> fetchBytes() async {
    var fullPath_ = await fullPath();
    var bytes_ = await File(fullPath_).readAsBytes();
    return bytes_;
  }

  Future<Uint8List> fetchBytesNoVideo() async {
    var meta_ = await meta.value;
    if(meta_.isVideo)
      return .fromList([]);
    var bytes_ = fetchBytes();
    return bytes_;
  }

  Future<Uint8List> fetchPreviewBytes() async {
    try {
      var fullPath_ = await fullPreviewPath();
      if(fullPath_ == null)
        return await bytes.value;
      var bytes_ = await File(fullPath_).readAsBytes();
      return bytes_;
    } catch(_) {
      return await bytes.value;
    }
  }

  Future<ImgMeta> fetchMeta() async {
    var metaPath = await fullMetaPath();
    var jsonString = await File(metaPath).readAsString();
    var json = jsonDecode(jsonString) as Map<String, dynamic>;
    var meta = ImgMeta.fromJson(json);
    return meta;
  }

  static Future<void> saveMeta(ImgMeta meta, Folder folder, String imgFilename) async {
    var metaPath = await fullMetaPathByImgFilename(folder, imgFilename);
    var json = meta.toJson();
    await File(metaPath).writeJsonAtomic(json);
  }

  Future<void> deleteFiles() async {
    try {
      var imgPath = await fullPath();
      var f = File(imgPath);
      if(await f.exists())
        await f.delete();
    } catch(_) {
    }

    try {
      var previewPath = await fullPreviewPath();
      if(previewPath != null) {
        var f = File(previewPath);
        if(await f.exists())
          await f.delete();
      }
    } catch(_) {
    }

    try {
      var metaPath = await fullMetaPath();
      var f = File(metaPath);
      if(await f.exists())
        await f.delete();
    } catch(_) {
    }

    folder.sizeNotifier.refreshSize();
  }

  static Future<Uint8List> generatePreview({
    required Uint8List imgBytes,
    required String previewDir,
    required String previewFilename,
    required int maxSize,
    required ImgMeta meta,
    required Future<void> saveFileFuture,
    required String imgFullPath,
  }) async {
    if(meta.isVideo)
      await saveFileFuture;
    await Directory(previewDir).create(recursive: true);
    var fullPath = '$previewDir/$previewFilename';
    if(meta.isVideo)
      imgBytes = await Channel.fetchFrame(imgFullPath, videoPreviewTimeSecs);
    var previewBytes = await FlutterImageCompress.compressWithList(
      imgBytes,
      minWidth: maxSize,
      minHeight: 1,
      quality: previewQuality,
      format: previewFormat,
      keepExif: false
    );
    File(fullPath).writeAsBytes(previewBytes);
    return previewBytes;
  }

  Widget favoriteBuilder(Widget Function(bool isFavorite) builder) {
    return folder.favorites.builder((favorites) {
      var isFavorite = favorites.indexes.contains(index);
      return builder(isFavorite);
    });
  }

  Future<PromptImage> getPromptImage() async {
    var meta = await this.meta.value;
    var img = await PromptImage.byId(meta.id);
    if(img != null)
      return img;
    var bytes = await this.bytes.value;
    img = .fromBytes(bytes, id: meta.hashId);
    return img;
  }

  static bool isVideoExtension(String ext) {
    if(ext.toLowerCase() == 'mp4')
      return true;
    return false;
  }
}
