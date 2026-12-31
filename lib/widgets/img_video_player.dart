// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:io';

import 'package:chewie/chewie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../api/api_params.dart';
import '../files/img.dart';
import '../util/global_config.dart';

class ImgVideoPlayer extends StatefulWidget {
  const ImgVideoPlayer({
    required this.img,
  });

  final Img img;

  @override
  State<ImgVideoPlayer> createState() => _ImgVideoPlayerState();
}

class _ImgVideoPlayerState extends State<ImgVideoPlayer> {
  VideoPlayerController? controller;
  ChewieController? chewieController;
  late bool useSimpleVideoPlayer;
  late double aspectRatio;

  @override
  void initState() {
    super.initState();
    useSimpleVideoPlayer = globalConfig.simpleVideoPlayer;
    init();
  }

  void init() async {
    var fullPath = await widget.img.fullPath();
    var meta = await widget.img.meta.value;
    controller = .file(File(fullPath));
    await controller!.initialize();
    aspectRatio = meta.requestParams[ApiParams.width] / meta.requestParams[ApiParams.height];
    controller!.setLooping(true);
    if(globalConfig.muteVideoByDefault)
      controller!.setVolume(0);
    if(!useSimpleVideoPlayer) {
      chewieController = ChewieController(
        videoPlayerController: controller!,
        autoPlay: false,
        looping: true,
        aspectRatio: aspectRatio,
        hideControlsTimer: const Duration(seconds: 1),
      );
    }
    setState((){});
  }

  Widget simpleVideoPlayer(VideoPlayerController controller) {
    return GestureDetector(
      onTap: () {
        if(controller.value.isPlaying)
          controller.pause();
        else
          controller.play();
      },
      child: VideoPlayer(controller),
    );
  }

  Widget notSoSimpleVideoPlayer(ChewieController chewieController) {
    return Chewie(
      controller: chewieController,
    );
  }

  @override
  Widget build(context) {
    if((chewieController == null && !useSimpleVideoPlayer) || controller == null)
      return const Center(child: CircularProgressIndicator());
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: useSimpleVideoPlayer
        ? simpleVideoPlayer(controller!)
        : notSoSimpleVideoPlayer(chewieController!),
    );
  }

  @override
  void dispose() {
    chewieController?.dispose();
    controller?.dispose();
    super.dispose();
  }
}
