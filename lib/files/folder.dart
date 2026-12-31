// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:path/path.dart' as path_lib;

import '../files/folders_manager.dart';
import '../files/img.dart';
import '../util/cached.dart';
import '../util/dir_size_notifier.dart';

part 'folder.g.dart';

@JsonSerializable()
class FolderParams {
  FolderParams({
    required this.enabled,
    required this.apiParams,
  });

  final List<String> enabled;
  final Map<String, dynamic> apiParams;

  static FolderParams fromJson(Map<String, dynamic> json) => _$FolderParamsFromJson(json);
  Map<String, dynamic> toJson() => _$FolderParamsToJson(this);
  FolderParams clone() => fromJson(jsonDecode(jsonEncode(toJson())));
}

@JsonSerializable()
class FolderFavorites {
  FolderFavorites({
    required this.indexes,
  });

  final List<int> indexes;

  static FolderFavorites fromJson(Map<String, dynamic> json) => _$FolderFavoritesFromJson(json);
  Map<String, dynamic> toJson() => _$FolderFavoritesToJson(this);
}

@JsonSerializable()
class Folder extends ChangeNotifier {
  static const previewSubDir = 'preview';

  static final allowedNameRx = RegExp(
    r'''^[\p{Letter}\p{Number}'"\$\-_,\(\)\[\]\{\}<>@!\?\|:_ ]+$''',
    unicode: true
  );
  static const maxNameLen = 128;
  static final filenameRx = RegExp(r'^(\d+).*\.(\w+)$');
  static final previewFilenameRx = RegExp(r'^(\d+).*\.(?:'+RegExp.escape(Img.previewExt)+r')$');

  String name;
  DateTime createdAt;

  @JsonKey(includeFromJson: false, includeToJson: false)
  Future<int>? calcSizeFuture;

  @JsonKey(includeToJson: false, includeFromJson: false)
  late var sizeNotifier = DirSizeNotifier(dirPath);

  @JsonKey(includeToJson: false, includeFromJson: false)
  late var images = Cached(_fetchImages);

  @JsonKey(includeToJson: false, includeFromJson: false)
  late var params = CachedJsonFile(
    filenameFunc: () async => '${await dirPath()}/params.json',
    fromJsonFunc: FolderParams.fromJson,
    emptyObjectFunc: () => FolderParams(apiParams: {}, enabled: []),
  );

  @JsonKey(includeToJson: false, includeFromJson: false)
  late var favorites = CachedJsonFile(
    filenameFunc: () async => '${await dirPath()}/favorites.json',
    fromJsonFunc: FolderFavorites.fromJson,
    emptyObjectFunc: () => FolderFavorites(indexes: []),
  );

  Folder({
    required this.name,
    required this.createdAt,
  });

  static String validateName(String name) {
    name = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if(name.isEmpty)
      throw Exception('Cannot be empty.');
    if(name.length > maxNameLen)
      throw Exception('Can be only $maxNameLen symbols long.');
    if(!allowedNameRx.hasMatch(name))
      throw Exception('Contains invalid symbols.');
    return name;
  }

  static Future<({String name, String path})> validateCanCreateName(String newName) async {
    newName = validateName(newName);
    var newPath = await dirPathByName(newName);
    if(await Directory(newPath).exists())
      throw Exception('The folder exists.');
    return (name: newName, path: newPath);
  }

  static Future<({String name, String path})?> validateCanRename(String newName, String oldName) async {
    newName = validateName(newName);
    if(newName == oldName)
      return null;
    var newPath = await dirPathByName(newName);
    if(await Directory(newPath).exists())
      throw Exception('The folder exists.');
    return (name: newName, path: newPath);
  }

  static Future<Folder> create(String name) async {
    var nameRes = await validateCanCreateName(name);
    var newFolder = Folder(
      name: nameRes.name,
      createdAt: .now()
    );
    await Directory(nameRes.path).create(recursive: true);
    return newFolder;
  }

  Future<void> rename(String newName) async {
    var nameRes = await validateCanRename(newName, name);
    if(nameRes == null)
      return;
    var oldPath = await dirPath();
    await Directory(oldPath).rename(nameRes.path);
    name = nameRes.name;
    notifyListeners();
  }

  static Future<String> dirPathByName(String name) async {
    var baseDir = await FoldersManager.baseDir();
    var path = '$baseDir/$name';
    return path;
  }

  Future<String> dirPath() async {
    var path = await dirPathByName(name);
    return path;
  }

  Future<List<Img>> _fetchImages() async {
    var dir = await dirPath();
    var previewDir = await previewDirPath();
    var images_ = <Img>[];
    var [entities, previewEntities] = await Future.wait([
      Directory(dir).list(followLinks: false).toList(),
      Directory(previewDir).list(followLinks: false).handleError((_){}).toList()
    ]);
    for(var entity in entities) {
      if(entity is! File)
        continue;
      var basename = path_lib.basename(entity.path);
      var m = filenameRx.firstMatch(basename);
      if(m == null)
        continue;
      var ext = m.group(2)!;
      if(ext == Img.metaExt)
        continue;
      var indexStr = m.group(1)!;
      var index = int.parse(indexStr);
      var previewEntity = previewEntities.firstWhereOrNull((previewEntity) {
        if(previewEntity is! File)
          return false;
        return path_lib.basenameWithoutExtension(previewEntity.path) == indexStr;
      });
      var previewPath = previewEntity?.path;
      images_.add(Img(
        index: index,
        filename: path_lib.basename(entity.path),
        previewFilename: previewPath != null ? path_lib.basename(previewPath) : null,
        folder: this
      ));
    }
    images_.sortBy<num>((img) => img.index);
    return images_;
  }

  Future<int> getNextImageIndex() async {
    var images_ = await images.value;
    var nextIndex = (images_.lastOrNull?.index ?? 0) + 1;
    return nextIndex;
  }

  Future<String> previewDirPath() async {
    var folderDir = await dirPath();
    var previewDir_ = '$folderDir/$previewSubDir';
    return previewDir_;
  }

  Future<void> addImg(Img img) async {
    var images_ = await images.value;
    images_.add(img);
    images.notify();
  }

  Future<void> deleteImg(Img img) async {
    var images_ = await images.value;
    try {
      await img.deleteFiles();
    } catch(_) {
    }
    images_.remove(img);
    images.notify();
  }

  Future<void> deleteDir() async {
    var images_ = await images.value;
    for(var img in images_) {
      try {
        await img.deleteFiles();
      } catch(_) {
      }
    }
    await params.delete();
    try {
      var dirPath_ = await dirPath();
      await Directory(dirPath_).delete(recursive: true);
    } catch(_) {
    }
  }

  Future<void> makeFavorite(Img img) async {
    if(img.folder != this)
      return;
    var favorites_ = await favorites.value;
    if(favorites_.indexes.contains(img.index))
      return;
    favorites_.indexes.add(img.index);
    favorites_.indexes.sort();
    favorites.notify();
    await favorites.save();
  }

  Future<void> makeNotFavorite(Img img) async {
    if(img.folder != this)
      return;
    var favorites_ = await favorites.value;
    if(!favorites_.indexes.remove(img.index))
      return;
    favorites.notify();
    await favorites.save();
  }

  Future<bool> isFavorite(Img img) async {
    if(img.folder != this)
      return false;
    var favorites_ = await favorites.value;
    var isFav = favorites_.indexes.contains(img.index);
    return isFav;
  }

  Future<void> toggleFavorite(Img img) async {
    if(await isFavorite(img))
      await makeNotFavorite(img);
    else
      await makeFavorite(img);
  }

  Future<void> unload() async {
    var images_ = await images.value;
    for(var img in images_)
      img.unload();
    // TODO: unload params and favorites
  }

  static Folder fromJson(Map<String, dynamic> json) => _$FolderFromJson(json);
  Map<String, dynamic> toJson() => _$FolderToJson(this);
}
