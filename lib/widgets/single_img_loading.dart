// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../api/api_params.dart';
import '../manage/download_manager.dart';
import '../widgets/img_loading.dart';
import '../widgets/saved_prompt_display.dart';

class SingleImgLoading extends StatefulWidget {
  const SingleImgLoading({
    required this.state,
  });

  final LoadingState state;

  @override
  State<SingleImgLoading> createState() => _SingleImgLoadingState();
}

class _SingleImgLoadingState extends State<SingleImgLoading> {
  Uint8List? previewBytes;

  @override
  Widget build(context) {
    return Column(
      children: [
        Expanded(
          child: ImgLoading(
            state: widget.state,
          )
        ),
        SavedPromptDisplay(
          prompt: widget.state.queueItem.apiParams[ApiParams.prompt] ?? '',
          negativePrompt: widget.state.queueItem.apiParams[ApiParams.negativePrompt] ?? '',
        )
      ],
    );
  }
}
