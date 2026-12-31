// SPDX-License-Identifier: AGPL-3.0-only

import 'package:material_ui/material_ui.dart';

import '../manage/download_manager.dart';
import '../pages/queue_page.dart';
import '../util/common.dart';

class QueueBtn extends StatelessWidget {
  @override
  Widget build(context) {
    return downloadManager.builder((loadingState, isPaused, items) {
      if(items.isEmpty)
        return const SizedBox.shrink();
      return GestureDetector(
        onTap: () {
          if(isPaused)
            downloadManager.unpauseQueue();
          else
            downloadManager.pauseQueue();
        },
        onLongPress: () {
          openPage(context, QueuePage());
        },
        child: Chip(
          padding: .zero,
          label: IntrinsicWidth(
            child: Column(
              mainAxisSize: .min,
              children: [
                Row(
                  mainAxisSize: .min,
                  children: [
                    if(loadingState != null)
                      const SizedBox(
                        height: 15,
                        width: 15,
                        child: CircularProgressIndicator(),
                      ),
                    Icon(isPaused ? Icons.play_arrow : Icons.pause),
                    Text('${items.length}'),
                  ],
                ),
                LinearProgressIndicator(
                  value: loadingState?.genFrameProgress.value?.overallPercent ?? 0.0,
                ),
                LinearProgressIndicator(
                  value: loadingState?.genFrameProgress.value?.currentPercent ?? 0.0,
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
