// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../files/folders_manager.dart';
import '../files/img.dart';
import '../files/prompt_image.dart';
import '../manage/download_manager.dart';
import '../manage/request_queue.dart';
import '../pages/img_info_page.dart';
import '../pages/multi_image_upload_page.dart';
import '../util/common.dart';
import '../widgets/control_buttons.dart';
import '../widgets/gallery.dart';
import '../widgets/images_viewer.dart';
import '../widgets/main_drawer.dart';
import '../widgets/main_menu.dart';
import '../widgets/prompt_images.dart';
import '../widgets/prompt_inputs.dart';

class MainPage extends StatefulWidget {
  const MainPage();

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  var promptController = TextEditingController();
  var negativePromptController = TextEditingController();
  var promptImages = <PromptImage>[];
  var pageController = PageController();
  var scrollController = ScrollController();
  var isMultiView = false;
  var curImgNotifier = ValueNotifier<Img?>(null);
  StreamSubscription? periodicStreamForPage;
  Img? animatedImg;
  late var heroAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
  Future<RequestQueueItem>? addingToQueue;

  @override
  void initState() {
    super.initState();
    pageController.addListener(_curImgListener);
    foldersManager.curFolder.addListener(_curImgListener);
    downloadManager.requestQueue.addListener(_curImgListener);
    // TODO: remove polling
    periodicStreamForPage = Stream.periodic(const Duration(milliseconds: 100)).listen((_) {
      _curImgListener();
    });
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    pageController.removeListener(_curImgListener);
    foldersManager.curFolder.removeListener(_curImgListener);
    downloadManager.requestQueue.removeListener(_curImgListener);
    periodicStreamForPage?.cancel();
    periodicStreamForPage = null;
    super.dispose();
  }

  var wasKeyboardClosed = true;

  @override
  void didChangeMetrics() {
    var bottomInset = View.of(context).viewInsets.bottom;
    var isKeyboardClosed = bottomInset == 0.0;
    if (isKeyboardClosed) {
      if(wasKeyboardClosed)
        return;
      FocusManager.instance.primaryFocus?.unfocus();
    }
    wasKeyboardClosed = isKeyboardClosed;
  }

  void _curImgListener() async {
    var curImg = await getCurImg();
    if(curImg != curImgNotifier.value)
      curImgNotifier.value = await getCurImg();
  }

  Future<Img?> getCurImg() async {
    if(isMultiView)
      return null;
    if(!pageController.hasClients)
      return null;
    var pageIndex = pageController.page?.round();
    if(pageIndex == null)
      return null;
    var curFolder = foldersManager.curFolder.value;
    if(curFolder == null)
      return null;
    var images = await curFolder.images.value;
    if(pageIndex >= images.length)
      return null;
    var image = images[pageIndex];
    return image;
  }

  Future<void> generateCustom(String prompt, String negativePrompt, List<PromptImage> promptImages) async {
    var wasLoading = downloadManager.isLoading();
    if(downloadManager.requestQueue.items.isEmpty)
      downloadManager.unpauseQueue();
    var newAddingToQueue = downloadManager.addToQueue(
      prompt,
      negativePrompt,
      promptImages,
      context,
    );
    setState(() {
      addingToQueue = newAddingToQueue;
    });
    var queueItem = await newAddingToQueue;
    if(wasLoading || !downloadManager.isLoading())
      return;

    // TODO: do not use hard-coded interval
    Future.delayed(const Duration(milliseconds: 100), () async {
      if(!pageController.hasClients)
        return;
      var images = await queueItem.folder.images.value;
      var pageIndex = pageController.page?.toInt();
      if(pageIndex == null)
        return;
      var distance = images.length - pageIndex;
      if(distance > 2) {
        pageController.jumpToPage(images.length);
      } else {
        pageController.animateToPage(
          images.length,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut
        );
      }
    });
  }

  Future<void> generate() async {
    await generateCustom(promptController.text, negativePromptController.text, promptImages);
  }

  @override
  Widget build(context) {
    return PopScope(
      canPop: false,
      child: ValueListenableBuilder(
        valueListenable: foldersManager.curFolder,
        builder: (context, curFolder, child) {
          return Scaffold(
            appBar: AppBar(
              title: Text(curFolder?.name ?? 'Kartinki'),
              actions: [MainMenu(
                pageController: pageController,
                curImgNotifier: curImgNotifier,
              )]
            ),
            body: Center(
              child:
                curFolder == null
                ? Center(
                  child: Builder(
                    builder: (context) {
                      return ElevatedButton(
                        onPressed: () {
                          Scaffold.of(context).openDrawer();
                        },
                        child: const Text('Open the folder')
                      );
                    }
                  ),
                )
                : Column(
                  children: [
                    Expanded(
                      child: ImagesViewer(
                        isMultiView: isMultiView,
                        pageController: pageController,
                        scrollController: scrollController,
                        heroAnim: heroAnim,
                        animatedImg: animatedImg,
                        onMultiViewChanged: (newIsMultiView) {
                          setState(() {
                            isMultiView = newIsMultiView;
                            if(isMultiView) {
                              var wInfo = PreviewWidthInfo.fromContext(context);
                              var i = (pageController.page ?? 0).toInt();
                              var rowIndex = (i / wInfo.countInRow).floor();
                              var yScroll = rowIndex * wInfo.size - MediaQuery.sizeOf(context).height / 4;
                              scrollController.position.jumpTo(yScroll);
                              animatedImg = curImgNotifier.value;
                              heroAnim.forward(from: 0);
                            } else {
                              animatedImg = null;
                            }
                            _curImgListener();
                          });
                        },
                        onPageChanged: () {
                          _curImgListener();
                        },
                        onGalleryRequested: () async {
                          await showGallery(context, curImgNotifier, pageController);
                        },
                      )
                    ),
                    PromptImages(
                      images: promptImages,
                      onRemoveImage: (bytes) {
                        setState(() {
                          promptImages.remove(bytes);
                        });
                      },
                      onReorder: (newImages) {
                        setState(() {
                          promptImages = newImages;
                        });
                      },
                    ),
                    PromptInputs(
                      promptController: promptController,
                      negativePromptController: negativePromptController,
                      onSubmitted: generate,
                    ),
                    FutureBuilder(
                      future: addingToQueue,
                      builder: (context, snapshot) {
                        var isAddingToQueue = snapshot.connectionState == .waiting || snapshot.connectionState == .active;
                        return ControlButtons(
                          curImg: curImgNotifier,
                          isAddingToQueue: isAddingToQueue,
                          onPromptCopy: (result) {
                            if(result.prompt != null)
                              promptController.text = result.prompt!;
                            if(result.negativePrompt != null)
                              negativePromptController.text = result.negativePrompt!;
                            if(result.images != null) {
                              setState(() {
                                if(result.clearExistingImages)
                                  promptImages = result.images!;
                                else
                                  promptImages.addAll(result.images!);
                                var tmpSet = <String>{};
                                promptImages.retainWhere((img) => tmpSet.add(img.id));
                              });
                            }
                          },
                          onGenerate: () {
                            generate();
                          },
                          onDeleted: () {
                            _curImgListener();
                          },
                          onNewPromptImage: (img) {
                            setState(() {
                              promptImages.add(img);
                            });
                          },
                          onBatchImageRequest: () async {
                            var result = await MultiImageUploadPage.open(
                              context,
                              promptController.text,
                              negativePromptController.text,
                            );
                            if(result == null)
                              return;
                            for(var image in result.images)
                              generateCustom(result.prompt, result.negativePrompt, [image]);
                          },
                          onEditCurrent: () async {
                            var img = curImgNotifier.value;
                            if(img == null)
                              return;
                            var promptImg = await img.getPromptImage();
                            setState(() {
                              promptImages.add(promptImg);
                            });
                          },
                          onInfoRequest: () async {
                            var img = curImgNotifier.value;
                            if(img == null)
                              return;
                            openPage<int>(context, ImgInfoPage(
                              initialImage: img,
                              parentPageController: pageController,
                            ));
                          },
                        );
                      },
                    ),
                  ],
                ),
            ),
            onDrawerChanged: (isOpened) {
              if(isOpened)
                FocusManager.instance.primaryFocus?.unfocus();
            },
            drawer: MainDrawer(
              onFolderSelected: (folder) async {
                var images = await folder.images.value;
                setState(() {
                  pageController = PageController(initialPage: images.length - 1);
                });
                if(images.isNotEmpty) {
                  while(!isMultiView && !pageController.hasClients)
                    await Future.delayed(const Duration(milliseconds: 100));
                } else {
                  setState(() {
                    isMultiView = false;
                  });
                }
                _curImgListener();
              },
            ),
          );
        },
      ),
    );
  }
}
