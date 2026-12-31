// SPDX-License-Identifier: AGPL-3.0-only

import 'package:material_ui/material_ui.dart';
import 'package:pad5/pad5.dart';
import 'package:path/path.dart' as path_lib;

import '../api/api_params.dart';
import '../extensions/string.dart';
import '../files/img.dart';

class ImgInfoPage extends StatefulWidget {
  const ImgInfoPage({
    required this.initialImage,
    required this.parentPageController,
  });

  final Img initialImage;
  final PageController parentPageController;

  @override
  State<ImgInfoPage> createState() => _ImgInfoPageState();
}

class _ImgInfoPageState extends State<ImgInfoPage> {
  PageController? controller;

  Widget loader(Widget Function(PageController controller, List<Img> images) builder) {
    return widget.initialImage.folder.images.builder((images) {
      var imageIndex = images.indexWhere((i) => i.index == widget.initialImage.index);
      var pageController = controller ??= PageController(initialPage: imageIndex);
      pageController.addListener(() {
        if(!widget.parentPageController.hasClients)
          return;
        var parentPage = widget.parentPageController.page?.round() ?? 0;
        var thisPage = pageController.page?.round() ?? 0;
        if(thisPage != parentPage)
          widget.parentPageController.jumpToPage(thisPage);
      });
      return builder(pageController, images);
    });
  }

  @override
  Widget build(context) {
    return Scaffold(
      appBar: AppBar(
        title: loader((controller, images) {
          return ListenableBuilder(
            listenable: controller,
            builder: (context, child) {
              var index = controller.page?.round() ?? controller.initialPage;
              var img = images[index];
              return Text(path_lib.basename(img.filename));
            },
          );
        })
      ),
      body: SafeArea(
        child: loader((controller, images) {
          return PageView.builder(
            controller: controller,
            itemCount: images.length,
            scrollDirection: .horizontal,
            itemBuilder: (context, index) {
              var img = images[index];
              return SingleChildScrollView(
                child: Column(
                  children: [
                    img.widget(),
                    img.meta.builder((meta) {
                      return ApiParams.names.builder((paramNames) {
                        return DataTable(
                          headingTextStyle: const TextStyle(
                            fontWeight: .bold,
                          ),
                          horizontalMargin: Pad.pad,
                          dataRowMaxHeight: .infinity,
                          columns: const [
                            DataColumn(label: Text('PARAM')),
                            DataColumn(label: Text('VALUE'), columnWidth: FlexColumnWidth()),
                          ],
                          columnSpacing: Pad.pad,
                          rows: meta.requestParams.entries.map((entry) {
                            return DataRow(
                              cells: [
                                DataCell(Text(paramNames[entry.key] ?? entry.key)),
                                DataCell(
                                  Text(
                                    entry.value.toString().withZWS(),
                                    overflow: .clip,
                                    softWrap: true,
                                    maxLines: 50,
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        );
                      });
                    }),
                  ],
                ),
              );
            },
          );
        }),
      ),
    );
  }
}
