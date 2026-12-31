// SPDX-License-Identifier: AGPL-3.0-only

import 'package:material_ui/material_ui.dart';

import '../extensions/value_listenable.dart';
import '../files/folder.dart';
import '../files/folders_manager.dart';
import '../files/img.dart';
import '../widgets/multi_img_view.dart';
import '../widgets/queue_btn.dart';
import '../widgets/single_img_view.dart';

class ImagesViewer extends StatefulWidget {
  const ImagesViewer({
    required this.isMultiView,
    required this.pageController,
    required this.scrollController,
    required this.onMultiViewChanged,
    required this.onPageChanged,
    required this.onGalleryRequested,
    required this.heroAnim,
    required this.animatedImg
  });

  final bool isMultiView;
  final PageController pageController;
  final ScrollController scrollController;
  final void Function(bool isMultiView) onMultiViewChanged;
  final void Function() onPageChanged;
  final void Function() onGalleryRequested;
  final AnimationController heroAnim;
  final Img? animatedImg;

  @override
  State<ImagesViewer> createState() => _ImagesViewerState();
}

class _ImagesViewerState extends State<ImagesViewer> {
  final stackKey = GlobalKey();

  Widget singleViewWidget(Folder curFolder) {
    return SingleImgView(
      key: ValueKey('folder-${curFolder.name}-single'),
      folder: curFolder,
      pageController: widget.pageController,
      onTap: () {
        widget.onGalleryRequested();
      },
      onDoubleTap: () {
        widget.onMultiViewChanged(true);
      },
      onPageChanged: () {
        widget.onPageChanged();
      },
    );
  }

  Widget multiViewWidget(Folder curFolder) {
    return MultiImgView(
      key: ValueKey('folder-${curFolder.name}-multi'),
      folder: curFolder,
      controller: widget.scrollController,
      onTap: (index) {
        widget.pageController.jumpToPage(index);
        widget.onMultiViewChanged(false);
      }
    );
  }

  @override
  Widget build(context) {
    var wInfo = PreviewWidthInfo.fromContext(context);
    return foldersManager.curFolder.builder((curFolder) {
      if(curFolder == null)
        return const SizedBox.shrink();
      return Stack(
        key: stackKey,
        children: [
          Visibility(
            visible: !widget.isMultiView,
            maintainSize: true,
            maintainState: true,
            maintainAnimation: true,
            child: singleViewWidget(curFolder),
          ),
          Visibility(
            visible: widget.isMultiView,
            maintainSize: true,
            maintainState: true,
            maintainAnimation: true,
            child: multiViewWidget(curFolder),
          ),
          AnimatedBuilder(
            animation: widget.heroAnim,
            builder: (context, child) {
              if(child == null || !widget.heroAnim.isAnimating || widget.animatedImg == null)
                return const SizedBox.shrink();
              var i = (widget.pageController.page ?? 0).toInt();
              var rowIndex = (i / wInfo.countInRow).floor();
              var indexInRow = i - rowIndex * wInfo.countInRow;
              var srcSize = MediaQuery.sizeOf(context);
              var srcRect = Rect.fromLTWH(
                0,
                100,
                srcSize.width,
                srcSize.height,
              );
              var destRect = Rect.fromLTWH(
                indexInRow * wInfo.size,
                rowIndex * wInfo.size - widget.scrollController.offset,
                wInfo.size,
                wInfo.size,
              );
              var rect = RectTween(begin: srcRect, end: destRect).evaluate(widget.heroAnim)!;

              return Positioned.fromRect(
                rect: rect,
                child: SizedBox.fromSize(
                  size: rect.size,
                  child: child,
                )
              );
            },
            child: widget.animatedImg?.widget(),
          ),
          Align(
            alignment: .topRight,
            child: QueueBtn(),
          ),
        ],
      );
    });
  }
}
