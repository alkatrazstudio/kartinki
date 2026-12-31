// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../extensions/value_listenable.dart';
import '../manage/download_manager.dart';

class ImgLoading extends StatefulWidget {
  ImgLoading({
    required this.state
  }): super(key: ValueKey(state.queueItem));

  final LoadingState state;

  @override
  State<ImgLoading> createState() => _ImgLoadingState();
}

class _ImgLoadingState extends State<ImgLoading> {
  Uint8List? previewBytes;

  @override
  Widget build(context) {
    return Stack(
      fit: .expand,
      children: [
        widget.state.genFrameProgress.builder((genFrameProgress) {
          var newPreviewBytes = genFrameProgress?.previewBytes;
          if(newPreviewBytes != null)
            previewBytes = newPreviewBytes;
          if(previewBytes == null)
            return const SizedBox.shrink();
          return Image.memory(
            previewBytes!,
            gaplessPlayback: true,
            fit: .contain,
            filterQuality: .none,
          );
        }),
        const Center(
          child: CircularProgressIndicator(),
        ),
      ],
    );
  }
}
