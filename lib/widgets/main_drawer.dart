// SPDX-License-Identifier: AGPL-3.0-only

import 'package:material_ui/material_ui.dart';

import '../dialogs/folder_name_dialog.dart';
import '../files/folder.dart';
import '../files/folders_manager.dart';
import '../files/prompt_image.dart';
import '../pages/folder_params_page.dart';
import '../util/common.dart';
import '../widgets/search_field.dart';

class MainDrawer extends StatefulWidget {
  const MainDrawer({
    required this.onFolderSelected,
  });

  final void Function(Folder) onFolderSelected;

  @override
  State<MainDrawer> createState() => _MainDrawerState();
}

class _MainDrawerState extends State<MainDrawer> {
  var search = '';

  @override
  Widget build(context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Row(
              mainAxisAlignment: .spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: () async {
                    var name = await showFolderNameDialog(
                      context: context,
                      title: 'Add a new folder',
                      text: 'Folder name'
                    );
                    if(name == null)
                      return;
                    var curFolder = foldersManager.curFolder.value;
                    var folder = await foldersManager.addFolder(name);
                    if(curFolder != null) {
                      try {
                        var curFolderParams = await curFolder.params.value;
                        var newFolderParams = curFolderParams.clone();
                        await folder.params.setValue(newFolderParams);
                        await folder.params.save();
                      } catch(_) {
                      }
                    }
                    foldersManager.setCurFolder(folder, false);
                    widget.onFolderSelected(folder);
                    Navigator.pop(context);
                    openPage(context, FolderParamsPage(folder: folder));
                  },
                  child: const Text('Add folder'),
                ),
                ListenableBuilder(
                  listenable: .merge([
                    foldersManager.sizeNotifier,
                    PromptImage.sizeNotifier
                  ]),
                  builder: (context, child) {
                    var foldersSize = foldersManager.sizeNotifier.value;
                    var promptsSize = PromptImage.sizeNotifier.value;
                    var totalSize = foldersSize + promptsSize;
                    var s = 'FOLDERS: ${fileSizeToString(foldersSize)}';
                    s += '\nPROMPTS: ${fileSizeToString(promptsSize)}';
                    s += '\nTOTAL: ${fileSizeToString(totalSize)}';
                    return Text(s);
                  },
                )
              ],
            ),
            Expanded(
              child: Column(
                children: [
                  SearchField(
                    autofocus: false,
                    onChanged: (s) => setState(() => search = s),
                  ),
                  foldersManager.folders.builder((folders) {
                    var searchFilter = search.trim().toUpperCase();
                    if(searchFilter.isNotEmpty)
                      folders = folders.where((folder) => folder.name.toUpperCase().contains(searchFilter)).toList();
                    return Expanded(
                      child: ListView.builder(
                        itemCount: folders.length,
                        itemBuilder: (context, index) {
                          var folder = folders[index];
                          return ListTile(
                            title: Text(
                              folder.name,
                              style: TextStyle(
                                fontWeight: folder == foldersManager.curFolder.value ? .bold : .normal
                              ),
                            ),
                            subtitle: ValueListenableBuilder(
                              valueListenable: folder.sizeNotifier,
                              builder: (context, value, child) {
                                return Text(
                                  folder.sizeNotifier.sizeString,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.inversePrimary
                                  )
                                );
                              },
                            ),
                            onTap: () async {
                              var f = foldersManager.setCurFolder(folder, true);
                              Navigator.pop(context);
                              await f;
                              widget.onFolderSelected(folder);
                            },
                          );
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
