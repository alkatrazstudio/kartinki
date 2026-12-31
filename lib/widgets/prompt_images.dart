// SPDX-License-Identifier: AGPL-3.0-only

import 'package:material_ui/material_ui.dart';

import '../files/prompt_image.dart';

class PromptImages extends StatelessWidget {
  const PromptImages({
    required this.images,
    required this.onRemoveImage,
    required this.onReorder,
  });

  final List<PromptImage> images;
  final void Function(PromptImage img) onRemoveImage;
  final void Function(List<PromptImage> img) onReorder;

  @override
  Widget build(context) {
    if(images.isEmpty)
      return const SizedBox.shrink();
    return SizedBox(
      height: 50,
      child: ReorderableListView(
        scrollDirection: .horizontal,
        onReorderItem: (oldIndex, newIndex) {
          var newImages = images;
          var img = newImages.removeAt(oldIndex);
          newImages.insert(newIndex, img);
          onReorder(newImages);
        },
        children: [
          for(var image in images)
            Container(
              key: ValueKey(image),
              width: 50,
              height: 50,
              alignment: .center,
              decoration: const BoxDecoration(
                border: .fromBorderSide(BorderSide(
                  color: Colors.white,
                )),
              ),
              child: GestureDetector(
                onDoubleTap: () {
                  onRemoveImage(image);
                },
                child: FutureBuilder(
                  future: image.getBytes(),
                  builder: (context, snapshot) {
                    var bytes = snapshot.data;
                    if(bytes == null)
                      return const CircularProgressIndicator();
                    return Image.memory(bytes);
                  },
                ),
              ),
            ),
        ],
    ));
  }
}
