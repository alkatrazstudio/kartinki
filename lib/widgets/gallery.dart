// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:pad5/pad5.dart';
import 'package:swipe_image_gallery/swipe_image_gallery.dart';

import '../files/img.dart';
import '../widgets/image_with_overlay.dart';

Future<void> showGallery(
  BuildContext context,
  ValueNotifier<Img?> curImgNotifier,
  PageController pageController,
) async {
  var img = curImgNotifier.value;
  if(img == null)
    return;
  var images = await img.folder.images.value;
  var overlayController = StreamController<Widget>.broadcast();
  try {
    await SwipeImageGallery(
      context: context,
      itemCount: images.length,
      itemBuilder: (context, index) => ImageWithOverlay(
        img: images[index],
        withGlobalKey: false,
        withHero: false
      ),
      initialIndex: images.indexWhere((i) => i.index == img.index),
      onSwipe: (index) {
        if(pageController.hasClients)
          pageController.jumpToPage(index);
        overlayController.add(Text(images[index].filename).padAll);
      },
      overlayController: overlayController,
      initialOverlay: Text(img.filename).padAll,
    ).show();
  } finally {
    overlayController.close();
  }
}
