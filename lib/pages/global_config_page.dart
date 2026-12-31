// SPDX-License-Identifier: AGPL-3.0-only

import 'package:material_ui/material_ui.dart';
import 'package:mega_form/mega_form.dart';

import '../api/api.dart';
import '../util/global_config.dart';

class GlobalConfigPage extends StatelessWidget {
  final controller = MegaFormController();

  @override
  Widget build(context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Global config'),
      ),
      body: SingleChildScrollView(
        child: MegaForm(
          controller: controller,
          child: Column(
            children: [
              MegaFormSettingsGroup(
                title: 'Connection',
                fields: [
                  MegaFormFieldString(
                    label: 'Base URL',
                    name: 'baseUrl',
                    initialValue: globalConfig.baseUrl,
                    maxLen: 255,
                    isRequired: true,
                  ),
                  MegaFormFieldString(
                    label: 'Authorization',
                    name: 'authorization',
                    initialValue: globalConfig.authorization,
                    maxLen: 255,
                    isRequired: false,
                  ),
                ],
              ),
              MegaFormSettingsGroup(
                title: 'Appearance',
                fields: [
                  MegaFormFieldBool(
                    label: 'Simple video player',
                    name: 'simpleVideoPlayer',
                    initialValue: globalConfig.simpleVideoPlayer,
                  ),
                  MegaFormFieldBool(
                    label: 'Mute video by default',
                    name: 'muteVideoByDefault',
                    initialValue: globalConfig.muteVideoByDefault,
                  ),
                ]
              ),
              MegaFormSettingsGroup(
                title: 'Privacy',
                fields: [
                  MegaFormFieldBool(
                    label: 'Hide window content in previews and disable screenshots',
                    name: 'flagSecure',
                    initialValue: globalConfig.flagSecure,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          var json = controller.save();
          if(json == null)
            return;

          globalConfig.baseUrl = json['baseUrl'];
          globalConfig.authorization = json['authorization'];
          globalConfig.simpleVideoPlayer = json['simpleVideoPlayer'];
          globalConfig.muteVideoByDefault = json['muteVideoByDefault'];
          globalConfig.flagSecure = json['flagSecure'];
          api.applyGlobalConfig();

          if(context.mounted)
            Navigator.of(context).pop();
        },
        child: const Icon(Icons.save)
      ),
    );
  }
}
