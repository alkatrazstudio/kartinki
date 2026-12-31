// SPDX-License-Identifier: AGPL-3.0-only

import 'package:material_ui/material_ui.dart';

import '../files/folder.dart';
import '../files/img.dart';
import '../manage/download_manager.dart';
import '../widgets/single_img_item.dart';
import '../widgets/single_img_loading.dart';

class SingleImgView extends StatefulWidget {
  const SingleImgView({
    super.key,
    required this.folder,
    required this.pageController,
    required this.onTap,
    required this.onDoubleTap,
    required this.onPageChanged,
  });

  final Folder folder;
  final PageController pageController;
  final GestureTapCallback onTap;
  final GestureTapCallback onDoubleTap;
  final VoidCallback onPageChanged;

  @override
  State<SingleImgView> createState() => _SingleImgViewState();
}

class _SingleImgViewState extends State<SingleImgView> {
  static const neighborsToLoad = 2;

  void loadNeighbors(List<Img> images, int curIndex) {
    for(var i = curIndex + 1; i < images.length && i < curIndex + 1 + neighborsToLoad; i++)
      images[i].bytes.value;
    for(var i = curIndex - 1; i >= 0 && i > curIndex - 1 - neighborsToLoad; i--)
      images[i].bytes.value;
  }

  @override
  Widget build(context) {
    return downloadManager.builder(
      (loadingState, isPaused, queueItems) => widget.folder.images.builder(
        (images) {
          var imagesCount = images.length;
          var itemsCount = images.length;
          if(loadingState != null) {
            itemsCount++;
          }
          if(itemsCount == 0)
            return const Center(child: Text('- no images -'));

          return PageView.builder(
            itemCount: itemsCount,
            scrollDirection: .horizontal,
            controller: widget.pageController,
            onPageChanged: (page) {
              widget.onPageChanged();
            },
            itemBuilder: (context, index) {
              if(index < imagesCount) {
                var img = images[index];
                loadNeighbors(images, index);
                return SingleImgItem(
                  key: ValueKey(img),
                  img: img,
                  onTap: widget.onTap,
                  onDoubleTap: widget.onDoubleTap,
                );
              }
              if(loadingState == null)
                return const SizedBox.shrink();
              return GestureDetector(
                onDoubleTap: widget.onDoubleTap,
                child: SingleImgLoading(state: loadingState),
              );
            }
          );
        },
      ),
    );
  }
}
