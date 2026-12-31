// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../extensions/file.dart';
import '../files/folder.dart';
import '../util/cached.dart';
import '../util/common.dart';

class FoldersManager {
  late var folders = Cached<List<Folder>>(_fetch);
  var curFolder = CachedNotifier<Folder?>(null);
  var sizeNotifier = ValueNotifier(0);

  FoldersManager() {
    curFolder.addListener(() {

    });
  }

  static Future<String> baseDir() async {
    var rootDir_ = await rootDir();
    var baseDir = '$rootDir_/folders';
    return baseDir;
  }

  Future<File> file() async {
    var dir = await baseDir();
    var filename = '$dir/folders.json';
    var file = File(filename);
    return file;
  }

  void refreshSize() async {
    var totalSize = 0;
    var folders_ = await folders.value;
    for(var folder in folders_)
      totalSize += folder.sizeNotifier.value;
    sizeNotifier.value = totalSize;
  }

  Future<void> addFolderListener(Folder folder) async {
    // TODO: remove listeners
    folder.addListener(() async {
      if(folder == curFolder.value)
        curFolder.notify();
      var folders_ = await folders.value;
      await saveList(folders_);
    });
    folder.sizeNotifier.addListener(() {
      refreshSize();
    });
  }

  Future<List<Folder>> _fetch() async {
    var f = await file();
    if(!await f.exists())
      return [];
    var json = await f.readAsString();
    try {
      var jsonList = jsonDecode(json) as List<dynamic>;
      var folders = jsonList.map((item) => Folder.fromJson(item)).toList();
      for(var folder in folders) {
        addFolderListener(folder);
        folder.sizeNotifier.refreshSize();
      }
      return folders;
    } catch(e) {
      return [];
    }
  }

  Future<void> saveList(List<Folder> folders) async {
    var f = await file();
    await f.writeJsonAtomic(folders);
  }

  Future<Folder> addFolder(String name) async {
    var newFolder = await Folder.create(name);
    var folders_ = await folders.value;
    folders_.insert(0, newFolder);
    await saveList(folders_);
    folders.notify();
    addFolderListener(newFolder);
    return newFolder;
  }

  Future<void> deleteFolder(Folder folder) async {
    var folders_ = await folders.value;
    try {
      await folder.deleteDir();
    } catch(_) {}
    if(curFolder.value == folder)
      curFolder.value = null;
    folders_.remove(folder);
    await saveList(folders_);
    folders.notify();
  }

  Future<void> renameFolder(Folder folder, String newName) async {
    await folder.rename(newName);
    folders.notify();
  }

  Future<void> setCurFolder(Folder folder, bool updateLastOpenedAt) async {
    var folders_ = await folders.value;
    var prevFolder = curFolder.value;
    if(prevFolder == folder)
      return;
    curFolder.value = folder;
    if(folders_.firstOrNull != folder) {
      // move the folder to the latest in the list
      folders_.remove(folder);
      folders_.insert(0, folder);
      await saveList(folders_);
      folders.notify();
    }
    // TODO: remove hard-coded delay
    if(prevFolder != null)
      Future.delayed(const Duration(seconds: 1)).then((value) => prevFolder.unload());
  }
}

final foldersManager = FoldersManager();

final curFolderProvider = stateProviderFromNotifier(foldersManager.curFolder);
