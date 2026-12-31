// SPDX-License-Identifier: AGPL-3.0-only

import 'package:typed_prefs/typed_prefs.dart';

part 'global_config.g.dart';

@TypedPrefs((
  baseUrl: '',
  embedPromptInFilename: false,
  authorization: '',
  simpleVideoPlayer: false,
  muteVideoByDefault: true,
  flagSecure: true,
))
class GlobalConfig {}

final globalConfig = GlobalConfig();
