// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:io';

import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api.dart';
import '../api/api_params.dart';
import '../dialogs/prompt_copy_dialog.dart';
import '../dialogs/save_dialog.dart';
import '../files/folder.dart';
import '../files/folders_manager.dart';
import '../files/img.dart';
import '../files/prompt_image.dart';
import '../manage/download_manager.dart';

class PromptCopyResult {
  String? prompt;
  String? negativePrompt;
  List<PromptImage>? images;
  bool clearExistingImages = false;
  FolderParams? folderParams;
  bool clearExistingParams = false;
  FolderParams? loraParams;
  bool clearExistingLoras = false;

  static Future<PromptCopyResult> from(Img img, [PromptCopyOptions? options]) async {
    var result = PromptCopyResult();
    options ??= PromptCopyOptions();
    var meta = await img.meta.value;
    if(options.prompt) {
      var s = (meta.requestParams[ApiParams.prompt] ?? '') as String;
      result.prompt = s.trim();
    }
    if(options.negativePrompt) {
      var s = (meta.requestParams[ApiParams.negativePrompt] ?? '') as String;
      result.negativePrompt = s.trim();
    }
    if(options.images != .none) {
      try {
        var promptImages = meta.requestParams[ApiParams.promptImages] as List<PromptImage>;
        result.images = promptImages;
      } catch(_) {
        result.images = [];
      }
    }
    result.clearExistingImages = options.images == .replace;
    return result;
  }
}

class ControlButtons extends StatelessWidget {
  const ControlButtons({
    required this.curImg,
    required this.onPromptCopy,
    required this.onGenerate,
    required this.onDeleted,
    required this.onNewPromptImage,
    required this.onBatchImageRequest,
    required this.onEditCurrent,
    required this.isAddingToQueue,
    required this.onInfoRequest,
  });

  final ValueNotifier<Img?> curImg;
  final void Function(PromptCopyResult result) onPromptCopy;
  final void Function() onGenerate;
  final void Function() onDeleted;
  final void Function(PromptImage img) onNewPromptImage;
  final void Function() onBatchImageRequest;
  final void Function() onEditCurrent;
  final void Function() onInfoRequest;
  final bool isAddingToQueue;

  Future<void> requestImage(ImageSource imageSource) async {
    var folderParams = await foldersManager.curFolder.value?.params.value;
    if(folderParams == null)
      return;
    var width = folderParams.apiParams[ApiParams.width] as int;
    var height = folderParams.apiParams[ApiParams.height] as int;
    var file = await ImagePicker().pickImage(
      source: imageSource
    );
    if(file == null)
      return;
    var croppedFile = await ImageCropper().cropImage(
      sourcePath: file.path,
      compressFormat: .png,
      compressQuality: 100,
      uiSettings: [
        AndroidUiSettings(
          lockAspectRatio: false,
          aspectRatioPresets: [
            CropAspectRatioPreset.original,
            CropAspectRatioPreset.square,
            AspectRatioCustom((width, height), '$width:$height'),
          ]
        )
      ]
    );
    if(croppedFile == null)
      return;
    try {
      var bytes = await croppedFile.readAsBytes();
      var img = PromptImage.fromBytes(bytes);
      onNewPromptImage(img);
    } finally {
      File(croppedFile.path).delete();
    }
  }

  @override
  Widget build(context) {
    return ValueListenableBuilder(
      valueListenable: curImg,
      builder: (context, curImg_, child) {
        return Row(
          mainAxisAlignment: .spaceAround,
          children: [
            IconButton(
              onPressed: curImg_ == null ? null : () async {
                var result = await PromptCopyResult.from(curImg_);
                onPromptCopy(result);
              },
              onLongPress: curImg_ == null ? null : () async {
                var options = await showPromptCopyDialog(context: context);
                if(options == null)
                  return;
                var result = await PromptCopyResult.from(curImg_, options);
                onPromptCopy(result);
              },
              icon: const Icon(Icons.text_rotate_vertical),
            ),
            IconButton(
              onPressed: isAddingToQueue ? null : () {
                onGenerate();
              },
              icon: isAddingToQueue
                ? const SizedBox(
                  height: 15,
                  width: 15,
                  child: CircularProgressIndicator()
                )
                : const Icon(Icons.play_arrow),
            ),
            downloadManager.builder((loadingState, isPaused, queueItems) {
              return IconButton(
                onPressed: loadingState == null ? null : () async {
                  try {
                    await api.interruptAll();
                  } catch(_) {
                  }
                  api.disconnect();
                },
                onLongPress: loadingState == null ? null : () async {
                  var currentItem = downloadManager.queueItemInProgress;
                  if(currentItem == null)
                    return;
                  try {
                    await api.interruptAll();
                  } catch(_) {
                    print(1);
                  }
                  await api.disconnect();
                  while(downloadManager.queueItemInProgress != null)
                    await Future.delayed(const Duration(milliseconds: 100));
                  downloadManager.removeFromQueue(currentItem);
                  downloadManager.unpauseQueue();
                },
                icon: const Icon(Icons.cancel),
              );
            }),
            if(curImg_ != null)
              curImg_.favoriteBuilder((isFav) {
                return IconButton(
                  onPressed: isFav ? null : () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Long press to delete'),
                        duration: Duration(seconds: 2),
                      )
                    );
                  },
                  onLongPress: isFav ? null : () async {
                    await curImg_.folder.deleteImg(curImg_);
                    onDeleted();
                  },
                  icon: const Icon(Icons.delete_forever),
                );
              })
            else
              const IconButton(
                onPressed: null,
                icon: Icon(Icons.delete_forever),
              ),
            if(curImg_ != null)
              curImg_.favoriteBuilder((isFav) {
                return IconButton(
                  onPressed: () {
                    curImg_.folder.toggleFavorite(curImg_);
                  },
                  icon: Icon(isFav == true ? Icons.favorite : Icons.favorite_border),
                );
              })
            else
              const IconButton(
                onPressed: null,
                icon: Icon(Icons.favorite_border),
              ),
            MenuAnchor(
              menuChildren: [
                MenuItemButton(
                  leadingIcon: const Icon(Icons.image),
                  onPressed: () async {
                    requestImage(.gallery);
                  },
                  child: const Text('Add image'),
                ),
                MenuItemButton(
                  leadingIcon: const Icon(Icons.photo_library),
                  onPressed: () async {
                    onBatchImageRequest();
                  },
                  child: const Text('Batch process images'),
                ),
                MenuItemButton(
                  leadingIcon: const Icon(Icons.camera_alt),
                  onPressed: () async {
                    requestImage(.camera);
                  },
                  child: const Text('Add photo'),
                ),
                MenuItemButton(
                  leadingIcon: const Icon(Icons.copy),
                  onPressed: curImg_ == null ? null : () async {
                    onEditCurrent();
                  },
                  child: const Text('Edit Current'),
                ),
                MenuItemButton(
                  leadingIcon: const Icon(Icons.info),
                  onPressed: curImg_ == null ? null : () async {
                    onInfoRequest();
                  },
                  child: const Text('Info'),
                ),
                MenuItemButton(
                  leadingIcon: const Icon(Icons.save),
                  onPressed: curImg_ == null ? null : () async {
                    showSaveDialog(context, curImg_);
                  },
                  child: const Text('Save'),
                ),
              ],
              builder: (context, controller, child) {
                return IconButton(
                  onPressed: () {
                    if (controller.isOpen) {
                      controller.close();
                    } else {
                      controller.open();
                    }
                  },
                  icon: const Icon(Icons.menu),
                );
              },
            )
          ],
        );
      },
    );
  }
}

class AspectRatioCustom implements CropAspectRatioPresetData {
  AspectRatioCustom(this.data, this.name);

  @override
  final String name;

  @override
  (int, int)? data;
}
