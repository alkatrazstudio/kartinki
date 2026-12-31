// SPDX-License-Identifier: AGPL-3.0-only

import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad5/pad5.dart';
import 'package:path/path.dart' as path_lib;

import '../api/api.dart';
import '../api/api_params.dart';
import '../api/methods/list_models.dart';
import '../files/folder.dart';

class LoraPage extends StatefulWidget {
  const LoraPage({
    required this.folder
  });

  final Folder folder;

  @override
  State<LoraPage> createState() => _LoraPageState();
}

class _FetchedData {
  const _FetchedData({
    required this.loras,
    required this.folderParams,
  });

  final List<Model> loras;
  final FolderParams folderParams;

  static Future<_FetchedData> load(Folder folder) async {
    var lorasFuture = api.listModels(.lora);
    var folderParamsFuture = folder.params.value;
    return _FetchedData(
      loras: await lorasFuture,
      folderParams: (await folderParamsFuture).clone(),
    );
  }
}

class _LoraItem {
  _LoraItem({
    required this.model,
    required double weight,
  }) {
    weightController.text = weight.toString();
  }

  final Model model;
  final weightController = TextEditingController();
}

class _LoraPageState extends State<LoraPage> {
  late Future<_FetchedData> fetchedDataFuture;
  var items = <_LoraItem>[];

  @override
  void initState() {
    super.initState();
    fetchedDataFuture = _FetchedData.load(widget.folder).then((fetchedData) async {
      await load(fetchedData);
      return fetchedData;
    });
  }

  Widget loraDropdown(_FetchedData data) {
    return DropdownButton(
      isExpanded: true,
      items: data.loras.where((lora) => items.firstWhereOrNull((loraItem) => loraItem.model == lora) == null).map((lora) {
        return DropdownMenuItem(
          value: lora,
          child: Text(path_lib.withoutExtension(lora.name)),
        );
      }).toList(),
      hint: const Align(
        alignment: .center,
        child: Text('- Select LoRA -'),
      ),
      onChanged: (model) {
        if(model == null)
          return;
        setState(() {
          items.add(_LoraItem(model: model, weight: 1));
        });
      },
    );
  }

  Widget currentLorasListWidget(_FetchedData data) {
    return ListView(
      children: items.map((item) {
        return Dismissible(
          key: ValueKey(item),
          onDismissed: (_) {
            setState(() {
              items.remove(item);
            });
          },
          background: Container(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Align(
              alignment: .centerRight,
              child: Icon(
                Icons.delete_forever,
                color: Theme.of(context).colorScheme.onPrimaryContainer
              ).padRight,
            ),
          ),
          direction: .endToStart,
          child: Card(
            key: ValueKey(item),
            child: Row(
              children: [
                Expanded(
                  child: Text(path_lib.withoutExtension(item.model.name))
                ),
                SizedBox(
                  width: 50,
                  child: TextField(
                    controller: item.weightController,
                  )
                )
              ],
            ).padHorizontal * 3,
          )
        );
      }).toList(),
    );
  }

  Future<void> save(_FetchedData data) async {
    var names = <String>[];
    var weights = <double>[];

    for(var item in items) {
      names.add(item.model.name);
      weights.add(double.tryParse(item.weightController.text) ?? 0);
    }

    data.folderParams.apiParams[ApiParams.loras] = names.join(',');
    data.folderParams.apiParams[ApiParams.loraWeights] = weights.join(',');
    data.folderParams.enabled.remove(ApiParams.loras);
    data.folderParams.enabled.remove(ApiParams.loraWeights);
    if(names.isNotEmpty) {
      data.folderParams.enabled.add(ApiParams.loras);
      data.folderParams.enabled.add(ApiParams.loraWeights);
    }
    await widget.folder.params.setValue(data.folderParams);
    await widget.folder.params.save();
  }

  Future<void> load(_FetchedData data) async {
    if(!data.folderParams.enabled.contains(ApiParams.loras))
      return;
    var names = ((data.folderParams.apiParams[ApiParams.loras] ?? '') as String).split(',');
    if(names.isEmpty)
      return;
    var weights = data.folderParams.enabled.contains(ApiParams.loraWeights)
      ? ((data.folderParams.apiParams[ApiParams.loraWeights] ?? '') as String).split(',')
      : [];
    for(var (i, name) in names.indexed) {
      var model = data.loras.firstWhereOrNull((lora) => lora.name == name);
      if(model == null)
        continue;
      var weight = weights.length > i ? double.tryParse(weights[i]) ?? 0.0 : 0.0;
      items.add(_LoraItem(model: model, weight: weight));
    }
  }

  @override
  Widget build(context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('LoRAs - ${widget.folder.name}')
      ),
      body: SafeArea(
        child: FutureBuilder(
          future: fetchedDataFuture,
          builder: (context, snapshot) {
            if(snapshot.hasError)
              return Text(snapshot.error!.toString());
            var fetchedData = snapshot.data;
            if(fetchedData == null)
              return const Center(child: CircularProgressIndicator());
            return Column(
              children: [
                loraDropdown(fetchedData),
                Expanded(
                  child: currentLorasListWidget(fetchedData)
                )
              ],
            );
          },
        )
      ),
      floatingActionButton: FutureBuilder(
        future: fetchedDataFuture,
        builder: (context, snapshot) {
          var fetchedData = snapshot.data;
          return FloatingActionButton(
            onPressed: fetchedData == null ? null : () async {
              await save(fetchedData);
              if(context.mounted)
                Navigator.of(context).pop();
            },
            child: const Icon(Icons.save),
          );
        },
      ),
    );
  }
}
