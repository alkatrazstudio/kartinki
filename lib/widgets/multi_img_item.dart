// SPDX-License-Identifier: AGPL-3.0-only

import 'package:material_ui/material_ui.dart';

import '../files/img.dart';

class MultiImgItem extends StatelessWidget {
  const MultiImgItem({
    required this.img,
    required this.onTap,
  });

  final Img img;
  final GestureTapCallback onTap;

  @override
  Widget build(context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          img.previewWidget(withGlobalKey: true),
          img.favoriteBuilder((isFav) {
            if(!isFav)
              return const SizedBox.shrink();
            return Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: .all(
                    color: Colors.redAccent.withValues(alpha: 0.85),
                    width: 3,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
