// SPDX-License-Identifier: AGPL-3.0-only

import 'package:material_ui/material_ui.dart';

import '../files/folder.dart';
import '../files/img.dart';
import '../manage/download_manager.dart';
import '../widgets/img_loading.dart';
import '../widgets/multi_img_item.dart';

class MultiImgView extends StatelessWidget {
  const MultiImgView({
    super.key,
    required this.folder,
    required this.onTap,
    required this.controller,
  });

  final Folder folder;
  final ScrollController controller;
  final void Function(int index) onTap;

  @override
  Widget build(context) {
    return downloadManager.builder( // TODO: return wrapper to reduce rebuilds
      (loadingState, isPaused, queueItems) => folder.images.builder(
        (images) {
          var imagesCount = images.length;
          var itemsCount = images.length;
          if(loadingState != null) {
            itemsCount++;
          }
          if(itemsCount == 0)
            return const Center(child: Text('- no images -'));

          var previewWidthInfo = PreviewWidthInfo.fromContext(context);
          return SafeArea(
            child: GridView.builder(
              controller: controller,
              itemCount: itemsCount,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: previewWidthInfo.countInRow,
              ),
              scrollCacheExtent: const .viewport(3),
              itemBuilder: (context, index) {
                if(index < imagesCount) {
                  var img = images[index];
                  return Center(
                    child: MultiImgItem(
                      img: img,
                      onTap: () {
                        onTap(index);
                      },
                    ),
                  );
                }
                if(loadingState == null)
                  return const SizedBox.shrink();
                return Center(
                  child: GestureDetector(
                    onTap: () {
                      onTap(index);
                    },
                    child: ImgLoading(state: loadingState),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
