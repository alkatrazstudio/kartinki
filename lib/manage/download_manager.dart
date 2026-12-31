// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:math';

import 'package:flutter_background/flutter_background.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../api/api.dart';
import '../api/api_params.dart';
import '../api/methods/generate_text_2_image.dart';
import '../extensions/value_listenable.dart';
import '../files/folders_manager.dart';
import '../files/img.dart';
import '../files/prompt_image.dart';
import '../manage/request_queue.dart';
import '../util/cached.dart';
import '../util/common.dart';
import '../util/global_config.dart';

class LoadingState {
  LoadingState({
    required this.queueItem
  });

  final genFrameProgress = ValueNotifier<GenFrameProgress?>(null);
  final RequestQueueItem queueItem;
}

class DownloadManager {
  final _loadingState = CachedNotifier<LoadingState?>(null);
  final _isPaused = ValueNotifier(false);
  final requestQueue = RequestQueue();
  final _rnd = Random();

  RequestQueueItem? get queueItemInProgress => _loadingState.value?.queueItem;

  Future<GenFrameImage> _downloadImage(Map<String, dynamic> params) async {
    await for(var genFrame in api.generateText2Image(params)) {
      switch(genFrame) {
        case GenFrameProgress():
          _loadingState.value!.genFrameProgress.value = genFrame;
          _loadingState.notify();
          break;

        case GenFrameImage():
          return genFrame;
      }
    }
    throw Exception('The request was interrupted.');
  }

  Future<RequestQueueItem> addToQueue(
    String prompt,
    String negativePrompt,
    List<PromptImage> promptImages,
    BuildContext context,
  ) async {
    var curFolder = foldersManager.curFolder.value;
    if(curFolder == null)
      throw Exception('No current folder.');
    prompt = prompt.trim();

    var folderParams = await curFolder.params.value;
    var params = <String, dynamic>{};
    for(var paramId in folderParams.enabled) {
      if(ApiParams.nonFolderParams.contains(paramId))
        continue;
      var val = folderParams.apiParams[paramId];
      if(val != null)
        params[paramId] = val;
    }
    for(var paramId in ApiParams.requiredFolderParams) {
      var val = folderParams.apiParams[paramId];
      if(val == null) {
        var paramTitle = (await ApiParams.names.value)[paramId] ?? [paramId];
        throw Exception('Required param $paramTitle is not set');
      }
      params[paramId] = val;
    }
    params[ApiParams.prompt] = prompt;
    negativePrompt = negativePrompt.trim();
    if(negativePrompt.isNotEmpty)
      params[ApiParams.negativePrompt] = negativePrompt;
    var userParams = {...params};

    if(promptImages.isNotEmpty) {
      var width = folderParams.apiParams[ApiParams.width] as int;
      var height = folderParams.apiParams[ApiParams.height] as int;
      var targetSizeImg = promptImages.first;
      var (newWidth, newHeight) = PromptImage.bestNewSize(targetSizeImg.width, targetSizeImg.height, width, height);
      params[ApiParams.width] = newWidth;
      params[ApiParams.height] = newHeight;
      params[ApiParams.promptImages] = promptImages.toList();
    }

    var seed = (params[ApiParams.seed] as int?) ?? -1;
    if(seed < 0)
      params[ApiParams.seed] = 0x100000000 * _rnd.nextInt(0x7FFFFFFF) + _rnd.nextInt(0x100000000);
    params[ApiParams.images] = 1;
    params[ApiParams.doNotSave] = true;
    params[ApiParams.batchSize] = 1;
    params[ApiParams.imageFormat] = 'PNG'; // TODO: set for video?

    var previewWidthInfo = PreviewWidthInfo.fromContext(context);
    var queueItem = RequestQueueItem(
      folder: curFolder,
      apiParams: params,
      userParams: userParams,
      previewWidthInfo: previewWidthInfo,
    );

    requestQueue.addItem(queueItem);
    if(_loadingState.value == null && !_isPaused.value)
      generate(queueItem);
    return queueItem;
  }

  Future<void> startPersistence() async {
    try {
      if(!await WakelockPlus.enabled)
        await WakelockPlus.enable();
    } catch(_) {
    }
    try {
      if(!FlutterBackground.isBackgroundExecutionEnabled) {
        var androidConfig = const FlutterBackgroundAndroidConfig(
          notificationTitle: 'flutter_background example app',
          notificationText: 'Background notification for keeping the example app running in the background',
          notificationImportance: .normal,
          notificationIcon: AndroidResource(
            name: 'ic_launcher'
          ), // Default is ic_launcher from folder mipmap
        );
        var backSucc = await FlutterBackground.initialize(androidConfig: androidConfig);
        if(!backSucc)
          print('FlutterBackground.initialize failed');
        backSucc = await FlutterBackground.enableBackgroundExecution();
        if(!backSucc)
          print('FlutterBackground.enableBackgroundExecution failed');
      }
    } catch(_) {
    }
  }

  Future<void> stopPersistence() async {
    try {
      if(await WakelockPlus.enabled)
        await WakelockPlus.disable();
    } catch(_) {
    }
    try {
      if(FlutterBackground.isBackgroundExecutionEnabled)
        await FlutterBackground.disableBackgroundExecution();
    } catch(_) {
    }
  }

  Future<void> generate(RequestQueueItem queueItem) async {
    _loadingState.value = LoadingState(queueItem: queueItem);
    await startPersistence();
    try {
      var t = DateTime.now().millisecondsSinceEpoch;
      var requestParams = await queueItem.getFinalRequestParams();
      PromptImage.sizeNotifier.refreshSize();
      var apiParams = await RequestQueueItem.requestParamsToApiParams(requestParams);
      var triesLeft = 10;
      GenFrameImage imageFrame;
      while(true) {
        try {
          imageFrame = await _downloadImage(apiParams);
          break;
        } catch(e) {
          if(api.cancelToken.isCancelled)
            rethrow;
          triesLeft--;
          if(triesLeft < 0)
            rethrow;
          await Future.delayed(const Duration(seconds: 1));
        }
      }
      var elapsedMs = DateTime.now().millisecondsSinceEpoch - t;
      var (ext, imgBytes) = dataUriToExtAndBytes(imageFrame.image);
      var isDataUri = imgBytes != null;
      if(!isDataUri) {
        imgBytes = await api.get(imageFrame.image);
        ext = extensionFromFilename(imageFrame.image);
      }
      var index = await queueItem.folder.getNextImageIndex();
      var name = globalConfig.embedPromptInFilename
        ? (apiParams['prompt'] ?? '')
        : '';

      var img = await Img.create(
        folder: queueItem.folder,
        index: index,
        name: name,
        ext: ext,
        bytes: imgBytes,
        meta: ImgMeta(
          id: PromptImage.newId(),
          hashId: PromptImage.idFromBytes(imgBytes),
          createdAt: .now(),
          requestParams: requestParams,
          responseMetadata: imageFrame.metadata,
          size: imgBytes.length,
          elapsedMs: elapsedMs,
          isVideo: Img.isVideoExtension(ext),
        ),
        previewMaxSize: queueItem.previewWidthInfo.pxSize
      );
      await queueItem.folder.addImg(img);
      _loadingState.value = null;
      if(!completeQueueItem(queueItem))
        await stopPersistence();
    } catch(e) {
      _loadingState.value = null;
      _isPaused.value = true;
      await stopPersistence();
    }
  }

  bool removeFromQueue(RequestQueueItem queueItem) {
    if(queueItem == queueItemInProgress)
      return false;
    requestQueue.remove(queueItem);
    return true;
  }

  bool completeQueueItem(RequestQueueItem queueItem) {
    requestQueue.remove(queueItem);
    if(_isPaused.value)
      return false;
    var nextItem = requestQueue.items.firstOrNull;
    if(nextItem == null)
      return false;
    generate(nextItem);
    return true;
  }

  void pauseQueue() {
    _isPaused.value = true;
  }

  void unpauseQueue() {
    _isPaused.value = false;
    if(_loadingState.value == null) {
      var nextItem = requestQueue.items.firstOrNull;
      if(nextItem != null)
        generate(nextItem);
    }
  }

  Widget builder(Widget Function(LoadingState? loadingState, bool isPaused, List<RequestQueueItem> queueItems) builderFunc) {
    return _loadingState.builder(
      (loadingState) => _isPaused.builder(
        (isPaused) => requestQueue.builder(
          (queueItems) => builderFunc(loadingState, isPaused, queueItems),
        ),
      ),
    );
  }

  bool isLoading() {
    return _loadingState.value != null;
  }
}

final downloadManager = DownloadManager();
