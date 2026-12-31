// SPDX-License-Identifier: AGPL-3.0-only

import 'package:material_ui/material_ui.dart';

import '../api/api_params.dart';
import '../files/folder.dart';
import '../files/img.dart';
import '../files/prompt_image.dart';

class RequestQueueItem {
  const RequestQueueItem({
    required this.folder,
    required this.apiParams,
    required this.userParams,
    required this.previewWidthInfo,
  });

  final Folder folder;
  final Map<String, dynamic> apiParams;
  final Map<String, dynamic> userParams;
  final PreviewWidthInfo previewWidthInfo;

  Future<Map<String, dynamic>> getFinalRequestParams() async {
    var request = <String, dynamic>{};
    var w = apiParams[ApiParams.width];
    var h = apiParams[ApiParams.height];
    for(var param in apiParams.entries) {
      if(param.value is List<PromptImage>) {
        var resizes = (param.value as List<PromptImage>).map((img) => (img, img.resize(w, h))).toList();
        var resizedImages = <PromptImage>[];
        for(var (img, resizeFuture) in resizes) {
          PromptImage resizedImage;
          try {
            resizedImage = await resizeFuture;
          } catch(e) {
            resizedImage = img;
          }
          resizedImage.save(); // don't wait
          resizedImages.add(resizedImage);
        }
        request[param.key] = resizedImages;
      } else {
        request[param.key] = param.value;
      }
    }
    return request;
  }

  static Future<Map<String, dynamic>> requestParamsToApiParams(Map<String, dynamic> apiParams) async {
    var request = <String, dynamic>{};
    for(var param in apiParams.entries) {
      if(param.value is List<PromptImage>) {
        var dataUrisFutures = (param.value as List<PromptImage>).map((img) => img.toDataUri());
        var dataUris = await Future.wait(dataUrisFutures);
        request[param.key] = dataUris.join('|');
      } else {
        request[param.key] = param.value;
      }
    }
    return request;
  }
}

class RequestQueue extends ChangeNotifier {
  var items = <RequestQueueItem>[];

  void addItem(RequestQueueItem item) {
    items.add(item);
    notifyListeners();
  }

  void clear() {
    items.clear();
    notifyListeners();
  }

  void remove(RequestQueueItem item) {
    items.remove(item);
    notifyListeners();
  }

  Widget builder(Widget Function(List<RequestQueueItem> items) builder) {
    return ListenableBuilder(
      listenable: this,
      builder: (context, child) => builder(items),
    );
  }
}
