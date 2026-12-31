// SPDX-License-Identifier: AGPL-3.0-only

import 'package:flutter_reorderable_grid_view/widgets/reorderable_builder.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../files/folder.dart';
import '../files/folders_manager.dart';
import '../files/img.dart';
import '../files/prompt_image.dart';
import '../util/common.dart';
import '../widgets/prompt_inputs.dart';

class MultiImageUploadPage extends StatefulWidget {
  const MultiImageUploadPage({
    required this.folder,
    required this.prompt,
    required this.negativePrompt,
    required this.images,
  });

  final Folder folder;
  final String prompt;
  final String negativePrompt;
  final List<PromptImage> images;

  @override
  State<MultiImageUploadPage> createState() => _MultiImageUploadPageState();

  static Future<List<PromptImage>> requestImages() async {
    var files = await ImagePicker().pickMultiImage();
    var images = <PromptImage>[];
    for(var file in files) {
      try {
        var bytes = await file.readAsBytes();
        var img = PromptImage.fromBytes(bytes);
        images.add(img);
      } catch(_) {
      }
    }
    return images;
  }

  static Future<MultiImageUploadPageResult?> open(BuildContext context, String prompt, String negativePrompt) async {
    var curFolder = foldersManager.curFolder.value;
    if(curFolder == null)
      return null;
    var images = await MultiImageUploadPage.requestImages();
    if(images.isEmpty)
      return null;
    var result = openPage<MultiImageUploadPageResult>(context, MultiImageUploadPage(
      folder: curFolder,
      prompt: prompt,
      negativePrompt: negativePrompt,
      images: images,
    ));
    return result;
  }
}

class MultiImageUploadPageResult {
  const MultiImageUploadPageResult({
    required this.images,
    required this.prompt,
    required this.negativePrompt,
  });

  final List<PromptImage> images;
  final String prompt;
  final String negativePrompt;
}

class _MultiImageUploadPageState extends State<MultiImageUploadPage> {
  var promptController = TextEditingController();
  var negativePromptController = TextEditingController();
  var images = <PromptImage>[];
  var scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    promptController.text = widget.prompt;
    negativePromptController.text = widget.negativePrompt;
    images.addAll(widget.images);
  }

  void onSubmitted() {

  }

  @override
  Widget build(BuildContext context) {
    var previewWidthInfo = PreviewWidthInfo.fromContext(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.folder.name} - batch process')
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ReorderableBuilder<PromptImage>.builder(
                scrollController: scrollController,
                itemCount: images.length,
                onReorder: (f) {
                  setState(() {
                    images = f(images);
                  });
                },
                childBuilder: (childBuilder) {
                  return GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: previewWidthInfo.countInRow,
                    ),
                    controller: scrollController,
                    itemCount: images.length,
                    scrollCacheExtent: const .viewport(3),
                    itemBuilder: (context, index) {
                      var img = images[index];
                      return childBuilder(
                        Center(
                          key: ValueKey(img.id),
                          child: GestureDetector(
                            onDoubleTap: () {
                              setState(() {
                                images.removeAt(index);
                              });
                            },
                            child: FutureBuilder(
                              future: img.getBytes(),
                              builder: (context, snapshot) {
                                if(snapshot.hasError)
                                  return const Icon(Icons.error);
                                var bytes = snapshot.data;
                                if(bytes == null)
                                  return const CircularProgressIndicator();
                                return Image.memory(bytes);
                              },
                            ),
                          ),
                        ),
                        index
                      );
                    },
                  );
                },
              ),
            ),
            PromptInputs(
              promptController: promptController,
              negativePromptController: negativePromptController,
              onSubmitted: onSubmitted,
            ),
            Row(
              mainAxisAlignment: .spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      images.clear();
                    });
                  },
                  child: const Text('Clear')
                ),
                ElevatedButton(
                  onPressed: () async {
                    var newImages = await MultiImageUploadPage.requestImages();
                    setState(() {
                      for(var image in newImages) {
                        if(!images.any((i) => i.id == image.id))
                          images.add(image);
                      }
                    });
                  },
                  child: const Text('Add')
                ),
                ElevatedButton(
                  onPressed: images.isEmpty ? null : () {
                    var result = MultiImageUploadPageResult(
                      images: images.toList(),
                      prompt: promptController.text.trim(),
                      negativePrompt: negativePromptController.text.trim()
                    );
                    Navigator.pop(context, result);
                  },
                  child: Text('Batch ${images.length} images')
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
