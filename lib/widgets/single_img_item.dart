// SPDX-License-Identifier: AGPL-3.0-only

import 'package:material_ui/material_ui.dart';

import '../api/api_params.dart';
import '../files/img.dart';
import '../widgets/image_with_overlay.dart';
import '../widgets/saved_prompt_display.dart';

class SingleImgItem extends StatefulWidget {
  const SingleImgItem({
    super.key,
    required this.img,
    required this.onTap,
    required this.onDoubleTap,
  });

  final Img img;
  final GestureTapCallback onTap;
  final GestureTapCallback onDoubleTap;

  @override
  State<SingleImgItem> createState() => _SingleImgItemState();
}

class _SingleImgItemState extends State<SingleImgItem> {
  @override
  Widget build(context) {
    return Column(
      children: [
        Expanded(
          child: ImageWithOverlay(
            img: widget.img,
            onTap: widget.onTap,
            onDoubleTap: widget.onDoubleTap,
          ),
        ),
        widget.img.meta.builder((meta) {
          return SavedPromptDisplay(
            prompt: meta.requestParams[ApiParams.prompt] ?? '',
            negativePrompt: meta.requestParams[ApiParams.negativePrompt] ?? '',
          );
        }),
      ],
    );
  }
}
