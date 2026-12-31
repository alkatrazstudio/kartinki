// SPDX-License-Identifier: AGPL-3.0-only

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api.dart';
import '../files/prompt_image.dart';
import '../pages/main_page.dart';
import '../util/common.dart';
import '../util/global_config.dart';

Future<void> appMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  await globalConfig.init();
  api.applyGlobalConfig();
  PromptImage.sizeNotifier.refreshSize();
  runApp(const ProviderScope(child: App()));
}

class App extends StatelessWidget {
  const App();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      key: appKey,
      title: 'Kartinki',
      theme: ThemeData(
        colorScheme: .fromSeed(seedColor: Colors.deepPurple),
      ),
      themeMode: .dark,
      darkTheme: ThemeData(
        brightness: .dark,
      ),
      home: const MainPage(),
    );
  }
}
