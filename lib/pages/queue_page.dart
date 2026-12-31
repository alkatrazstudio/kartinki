// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../api/api_params.dart';
import '../manage/download_manager.dart';

class QueuePage extends StatelessWidget {
  @override
  Widget build(context) {
    return downloadManager.builder((loadingState, isPaused, queueItems) {
      return Scaffold(
        appBar: AppBar(
          title: Text('Queue: ${queueItems.length}'),
        ),
        body: SafeArea(
          child: ListView.builder(
            itemCount: queueItems.length,
            itemBuilder: (context, index) {
              var queueItem = queueItems[index];
              var displayMap = Map.from(queueItem.apiParams);
              if(displayMap.containsKey(ApiParams.promptImages))
                displayMap[ApiParams.promptImages] = '...';
              var json = jsonEncode(displayMap);
              return ListTile(
                subtitle: Text(json),
                trailing: queueItem == downloadManager.queueItemInProgress
                  ? const CircularProgressIndicator()
                  : IconButton(
                    onPressed: () {
                      downloadManager.removeFromQueue(queueItem);
                    },
                    icon: const Icon(Icons.delete_forever)
                  ),
              );
            },
          ),
        ),
      );
    });
  }
}
