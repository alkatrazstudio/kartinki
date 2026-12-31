// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../api/api_params.dart';
import '../files/img.dart';
import '../files/prompt_image.dart';

class ImageWithOverlay extends StatefulWidget {
  const ImageWithOverlay({
    super.key,
    required this.img,
    this.onTap,
    this.onDoubleTap,
    this.withHero = true,
    this.withGlobalKey = true,
  });

  final Img img;
  final GestureTapCallback? onTap;
  final GestureTapCallback? onDoubleTap;
  final bool withHero;
  final bool withGlobalKey;

  @override
  State<ImageWithOverlay> createState() => _ImageWithOverlayState();
}

class _ImageWithOverlayState extends State<ImageWithOverlay> {
  Future<Uint8List?>? overlayFuture;
  var showOverlay = false;

  Future<Uint8List?> getOverlay() async {
    var meta = await widget.img.meta.value;
    var promptImages = (meta.requestParams[ApiParams.promptImages] ?? []) as List<PromptImage>;
    if(promptImages.isEmpty)
      return null;
    var promptImage = promptImages.first;
    return await promptImage.getBytes();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onDoubleTap: widget.onDoubleTap,
      onLongPressStart: (details) {
        setState(() {
          overlayFuture ??= getOverlay();
          showOverlay = true;
        });
      },
      onLongPressEnd: (details) {
        setState(() {
          showOverlay = false;
        });
      },
      child: overlayFuture == null || !showOverlay
        ? widget.img.widget(withGlobalKey: widget.withGlobalKey, withHero: widget.withHero)
        : FutureBuilder(
          future: overlayFuture,
          builder: (context, snapshot) {
            var overlayBytes = snapshot.data;
            if(overlayBytes == null) {
              return widget.img.widget(withGlobalKey: widget.withGlobalKey, withHero: widget.withHero);
            }
            return Image.memory(
              overlayBytes,
              fit: .contain,
              filterQuality: .medium,
            );
          },
        ),
    );
  }
}
