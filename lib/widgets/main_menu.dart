// SPDX-License-Identifier: AGPL-3.0-only

import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_params.dart';
import '../dialogs/confirm_dialog.dart';
import '../dialogs/export_dialog.dart';
import '../dialogs/folder_name_dialog.dart';
import '../extensions/value_listenable.dart';
import '../files/folders_manager.dart';
import '../files/img.dart';
import '../manage/download_manager.dart';
import '../pages/folder_params_page.dart';
import '../pages/global_config_page.dart';
import '../pages/help_page.dart';
import '../pages/lora_page.dart';
import '../util/common.dart';
import '../widgets/gallery.dart';

class MainMenuItem {
  MainMenuItem(this.title, this.icon, this.onSelected);

  final Widget title;
  final IconData icon;
  final void Function(BuildContext context) onSelected;
}

class MainMenu extends StatelessWidget {
  const MainMenu({
    required this.pageController,
    required this.curImgNotifier,
  });

  final PageController pageController;
  final ValueNotifier<Img?> curImgNotifier;

  @override
  Widget build(BuildContext context) {
    return foldersManager.curFolder.builder((curFolder) {
      return PopupMenuButton<MainMenuItem>(
        onSelected: (item) {
          item.onSelected(context);
        },
        onOpened: () {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        itemBuilder: (context) {
          var items = [
            if(curFolder != null)
              MainMenuItem(const Text('Params'), Icons.rule_folder, (context) {
                openPage(context, FolderParamsPage(folder: curFolder));
              }),
            if(curFolder != null)
              MainMenuItem(
                curFolder.params.optionalBuilder((params) {
                  var count = 0;
                  if(params != null) {
                    var loraStr = params.enabled.contains(ApiParams.loras) ? (params.apiParams[ApiParams.loras] ?? '') as String : '';
                    if(loraStr.isNotEmpty) {
                      count = loraStr.split(',').length;
                    }
                  }
                  if(count > 0)
                    return Text('LoRAs ($count)');
                  return const Text('LoRAs');
                }),
               Icons.account_tree, (context) {
                  openPage(context, LoraPage(folder: curFolder));
                }
              ),
            if(curFolder != null)
              MainMenuItem(const Text('Gallery'), Icons.wallpaper, (context) async {
                await showGallery(context, curImgNotifier, pageController);
              }),
            if(curFolder != null)
              MainMenuItem(const Text('Rename'), Icons.drive_file_rename_outline_rounded, (context) async {
                var curFolderItem = downloadManager.requestQueue.items.firstWhereOrNull((item) => item.folder == curFolder);
                if(curFolderItem != null) {
                  popupMsg(context, 'Cannot rename this folder because it\'s in the queue.');
                  return;
                }
                var name = await showFolderNameDialog(
                  context: context,
                  title: 'Rename folder',
                  text: 'Folder name',
                  name: curFolder.name,
                );
                if(name == null)
                  return;
                await foldersManager.renameFolder(curFolder, name);
              }),
            if(curFolder != null)
              MainMenuItem(const Text('Clean'), Icons.cleaning_services, (context) async {
                if(!await showConfirmDialog(context, 'Clean this folder?', 'Do you want to remove all non-favorite images from this folder "${curFolder.name}"? This cannot be undone.'))
                  return;
                var favIndexes = (await curFolder.favorites.value).indexes;
                var images = (await curFolder.images.value).toList();
                for(var image in images) {
                  if(!favIndexes.contains(image.index))
                    await curFolder.deleteImg(image);
                }
              }),
            if(curFolder != null)
              MainMenuItem(const Text('Delete'), Icons.delete, (context) async {
                if(await showConfirmDialog(
                  context,
                  'Remove folder',
                  'Remove the folder ${curFolder.name}? This cannot be undone.'
                )) {
                  await foldersManager.deleteFolder(curFolder);
                }
              }),
            MainMenuItem(const Text('Export'), Icons.save_alt, (context) async {
              showExportDialog(context);
            }),
            MainMenuItem(const Text('Settings'), Icons.settings, (context) {
              openPage(context, GlobalConfigPage());
            }),
            MainMenuItem(const Text('Help'), Icons.help, (context) async {
              showHelpPage(context);
            }),
          ];
          return items.map((item) => PopupMenuItem<MainMenuItem>(
            value: item,
            child: ListTile(
              leading: Icon(item.icon),
              title: item.title
            )
          )).toList();
        },
      );
    });
  }
}
