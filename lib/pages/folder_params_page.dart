// SPDX-License-Identifier: AGPL-3.0-only

import 'package:collection/collection.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mega_form/mega_form.dart';
import 'package:path/path.dart' as path_lib;

import '../api/api.dart';
import '../api/api_params.dart';
import '../api/methods/list_t2i_params.dart';
import '../extensions/value_listenable.dart';
import '../files/folder.dart';
import '../widgets/search_field.dart';

class FolderParamsPage extends StatefulWidget {
  const FolderParamsPage({
    required this.folder
  });

  final Folder folder;

  @override
  State<FolderParamsPage> createState() => _FolderParamsPageState();
}

class _FetchedData {
  const _FetchedData({
    required this.apiParams,
    required this.folderParams,
  });

  final T2IParams apiParams;
  final FolderParams folderParams;

  static Future<_FetchedData> load(Folder folder) async {
    var apiParamsFuture = api.listT2IParams();
    ApiParams.saveNames(apiParamsFuture);
    var folderParamsFuture = folder.params.value;
    return _FetchedData(
      apiParams: await apiParamsFuture,
      folderParams: (await folderParamsFuture).clone(),
    );
  }
}

class _FolderParamsPageState extends State<FolderParamsPage> {
  late var fetchedDataFuture = _FetchedData.load(widget.folder);
  var controller = MegaFormController();
  var formStateNotifier = ValueNotifier<Map<String, dynamic>?>(null);
  var onlyEnabled = true;
  var search = '';

  static const String swapSizeId = 'swap-size';

  static Widget? fieldWidget(T2IParam param, FolderParams folderParams, Map<String, dynamic>? formState, MegaFormController controller) {
    return switch (param.type) {
      .decimal => _FieldDecimal(key: ValueKey(param), param: param, folderParams: folderParams, formState: formState),
      .integer => _FieldInteger(key: ValueKey(param), param: param, folderParams: folderParams, formState: formState),
      .boolean => _FieldBoolean(key: ValueKey(param), param: param, folderParams: folderParams, formState: formState),
      .text => _FieldText(key: ValueKey(param), param: param, folderParams: folderParams, formState: formState),
      .dropdown || .model => _FieldDropdown(key: ValueKey(param), param: param, folderParams: folderParams, formState: formState),
      .list => _FieldList(key: ValueKey(param), param: param, folderParams: folderParams, formState: formState),
      _ => param.id == swapSizeId ? _FieldSwitchSize(key: ValueKey(param), param: param, folderParams: folderParams, formState: formState, controller: controller) : null,
    };
  }

  static List<Widget> buildGroups(
    _FetchedData fetchedData,
    Map<String, dynamic>? formState,
    bool onlyEnabled,
    String search,
    MegaFormController controller,
  ) {
    var fieldsPerGroup = <String, ({T2IParamGroup group, List<T2IParam> fields})>{};
    var nullGroup = T2IParamGroup();
    nullGroup.id = 'null';
    nullGroup.name = 'Misc';
    nullGroup.priority = 1_000_000;
    for(var param in fetchedData.apiParams.list) {
      var group = fetchedData.apiParams.groupForParam(param);
      group ??= nullGroup;
      var groupRec = fieldsPerGroup[group.id] ??= (group: group, fields: []);
      groupRec.fields.add(param);
    }

    var groupsArr = fieldsPerGroup.values.toList();
    groupsArr.sortBy<num>((g) => g.group.priority);
    for(var groupRec in groupsArr)
      groupRec.fields.sortBy<num>((p) => p.priority);

    var sizeGroup = groupsArr.firstWhereOrNull((g) => g.fields.any((f) => f.id == ApiParams.height));
    if(sizeGroup != null) {
      var param = T2IParam();
      param.id = swapSizeId;
      sizeGroup.fields.add(param);
    }

    var groupWidgets = <Widget>[];
    for(var groupRec in groupsArr) {
      var hasShown = false;
      var fieldWidgets = <Widget>[];
      for(var field in groupRec.fields) {
        if(field.id == ApiParams.model)
          continue;
        if(ApiParams.nonFolderParams.contains(field.id))
          continue;
        if(ApiParams.hiddenFolderParams.contains(field.id))
          continue;
        var widget = fieldWidget(field, fetchedData.folderParams, formState, controller);
        if(widget == null)
          continue;
        var isShown = (
          search.isEmpty || field.name.toLowerCase().contains(search)
        ) && (
          !onlyEnabled || _FieldWidget.isEnabledBy(fetchedData.folderParams, field, formState)
        );
        if(isShown)
          hasShown = true;
        fieldWidgets.add(Visibility(
          maintainState: true,
          visible: isShown,
          child: widget,
        ));
      }
      if(fieldWidgets.isNotEmpty) {
        groupWidgets.add(Visibility(
          maintainState: true,
          visible: hasShown,
          child: MegaFormSettingsGroup(
            title: groupRec.group.name,
            fields: fieldWidgets,
          )
        ));
      }
    }
    return groupWidgets;
  }

  static Widget modelGroupWidget(_FetchedData fetchedData, Map<String, dynamic>? formState, String search) {
    var param = fetchedData.apiParams.list.firstWhereOrNull((p) => p.id == ApiParams.model);
    if(param == null)
      throw Exception('No model param in API');
    param.values = fetchedData.apiParams.models.stableDiffusion;
    param.valueNames = param.values!.map((m) => path_lib.withoutExtension(m)).toList();
    var isShown = search.isEmpty || param.name.toLowerCase().contains(search);
    return Visibility(
      maintainState: true,
      visible: isShown,
      child: MegaFormSettingsGroup(
        title: 'Model',
        fields: [
          _FieldDropdown(
            key: ValueKey(param),
            param: param,
            folderParams: fetchedData.folderParams,
            formState: formState,
            vertical: true,
          ),
        ],
      ),
    );
  }

  Widget paramsWidget() {
    return FutureBuilder(
      future: fetchedDataFuture,
      builder: (context, snapshot) {
        if(snapshot.hasError)
          return Text(snapshot.error?.toString() ?? 'Error');
        var fetchedData = snapshot.data;
        if(fetchedData == null)
          return const Center(child: CircularProgressIndicator());
        return SingleChildScrollView(
          child: formStateNotifier.builder((formState) {
            var groups = buildGroups(fetchedData, formState, onlyEnabled, search, controller);
            var modelGroup = modelGroupWidget(fetchedData, formState, search);
            groups.insert(0, modelGroup);
            return MegaForm(
              controller: controller,
              child: Column(
                children: groups
              ),
              onChanged: (state) {
                formStateNotifier.value = state;
              },
            );
          })
        );
      },
    );
  }

  Widget saveBtnWidget() {
    return FloatingActionButton(
      onPressed: () async {
        var json = controller.save();
        if(json == null)
          return;

        var fetchedData = await fetchedDataFuture;
        for(var param in fetchedData.apiParams.list) {
          if(ApiParams.nonFolderParams.contains(param.id))
            continue;
          if(ApiParams.hiddenFolderParams.contains(param.id))
            continue;
          fetchedData.folderParams.enabled.remove(param.id);
          if(json[_FieldEnabler.fieldNameFor(param.id)] ?? false)
            fetchedData.folderParams.enabled.add(param.id);
          var val = json[param.id];
          if(val == null)
            continue;
          if(param.type == .list)
            fetchedData.folderParams.apiParams[param.id] = (val as List<dynamic>).join(',');
          else
            fetchedData.folderParams.apiParams[param.id] = val;
        }
        await widget.folder.params.setValue(fetchedData.folderParams);
        await widget.folder.params.save();

        if(context.mounted)
          Navigator.of(context).pop();
      },
      child: const Icon(Icons.save)
    );
  }

  @override
  Widget build(context) {
    return Scaffold(
      appBar: AppBar(
        title: SearchField(
          autofocus: false,
          onChanged: (s) => setState(() => search = s)
        )
      ),
      body: Column(
        children: [
          Expanded(
            child: paramsWidget(),
          ),
          Card(
            child: CheckboxListTile(
              title: const Text('only enabled'),
              value: onlyEnabled,
              controlAffinity: .leading,
              onChanged: (newValue) {
                setState(() {
                  onlyEnabled = newValue ?? false;
                });
              },
            ),
          ),
        ],
      ),
      floatingActionButton: saveBtnWidget(),
    );
  }
}

class _FieldEnabler extends StatelessWidget {
  const _FieldEnabler({
    required this.param,
    required this.folderParams
  });

  final T2IParam param;
  final FolderParams folderParams;

  @override
  Widget build(context) {
    if(_FieldWidget.isAlwaysEnabled(param))
      return const SizedBox.shrink();
    return FormBuilderField<bool>(
      name: fieldNameFor(param.id),
      initialValue: folderParams.enabled.contains(param.id),
      builder: (field) {
        return Switch(
          value: field.value ?? false,
          onChanged: (value) {
            field.didChange(value);
          },
        );
      }
    );
  }

  static String fieldNameFor(String fieldId) => '$fieldId.enabled';
}

abstract class _FieldWidget extends StatelessWidget {
  const _FieldWidget({
    super.key,
    required this.param,
    required this.folderParams,
    required this.formState
  });

  final T2IParam param;
  final FolderParams folderParams;
  final Map<String, dynamic>? formState;

  bool get isEnabled => isEnabledBy(folderParams, param, formState);

  static bool isAlwaysEnabled(T2IParam param) {
    return ApiParams.requiredFolderParams.contains(param.id) || param.id == _FolderParamsPageState.swapSizeId;
  }

  static bool isEnabledBy(FolderParams folderParams, T2IParam param, Map<String, dynamic>? formState) {
    if(isAlwaysEnabled(param))
      return true;
    if(formState?[_FieldEnabler.fieldNameFor(param.id)] ?? folderParams.enabled.contains(param.id))
      return true;
    return false;
  }

  Widget Function(String) get afterLabelBuilder => (_) => _FieldEnabler(param: param, folderParams: folderParams);
}

class _FieldDecimal extends _FieldWidget {
  const _FieldDecimal({
    super.key,
    required super.param,
    required super.folderParams,
    required super.formState,
  });

  @override
  Widget build(context) {
    return MegaFormFieldNum<double>(
      typeName: 'float',
      label: param.name,
      help: param.description,
      name: param.id,
      isEnabled: isEnabled,
      initialValue: folderParams.apiParams[param.id] as num? ?? double.tryParse(param.defaultStr) ?? 0.0,
      min: param.min,
      minInclusive: true,
      max: param.max > param.min ? param.max : null,
      maxInclusive: true,
      afterLabelBuilder: afterLabelBuilder,
    );
  }
}

class _FieldInteger extends _FieldWidget {
  const _FieldInteger({
    super.key,
    required super.param,
    required super.folderParams,
    required super.formState,
  });

  @override
  Widget build(context) {
    return MegaFormFieldNum<int>(
      typeName: 'integer',
      label: param.name,
      help: param.description,
      name: param.id,
      isEnabled: isEnabled,
      initialValue: folderParams.apiParams[param.id] as int? ?? int.tryParse(param.defaultStr) ?? 0,
      min: param.min.round(),
      minInclusive: true,
      max: param.max > param.min ? param.max.round() : null,
      maxInclusive: true,
      afterLabelBuilder: afterLabelBuilder,
    );
  }
}

class _FieldBoolean extends _FieldWidget {
  const _FieldBoolean({
    super.key,
    required super.param,
    required super.folderParams,
    required super.formState,
  });

  @override
  Widget build(context) {
    return MegaFormFieldBool(
      label: param.name,
      help: param.description,
      name: param.id,
      isEnabled: isEnabled,
      initialValue: folderParams.apiParams[param.id] as bool? ?? bool.tryParse(param.defaultStr) ?? false,
      afterLabelBuilder: afterLabelBuilder,
    );
  }
}

class _FieldText extends _FieldWidget {
  const _FieldText({
    super.key,
    required super.param,
    required super.folderParams,
    required super.formState,
  });

  @override
  Widget build(context) {
    return MegaFormFieldString(
      label: param.name,
      help: param.description,
      name: param.id,
      isEnabled: isEnabled,
      isRequired: false,
      initialValue: folderParams.apiParams[param.id] as String? ?? '',
      afterLabelBuilder: afterLabelBuilder,
    );
  }
}

class _FieldDropdown extends _FieldWidget {
  const _FieldDropdown({
    super.key,
    required super.param,
    required super.folderParams,
    required super.formState,
    this.vertical = false,
  });

  final bool vertical;

  @override
  Widget build(context) {
    String? initialValue;
    if(folderParams.apiParams.containsKey(param.id))
      initialValue = folderParams.apiParams[param.id].toString();
    else
      initialValue = param.defaultStr;
    if(!(param.values?.contains(initialValue) ?? false))
      initialValue = null;
    return MegaFormFieldDropdown<String?>(
      label: param.name,
      help: param.description,
      name: param.id,
      isEnabled: isEnabled,
      vertical: vertical,
      items: param.values?.mapIndexed((i, value) => DropdownMenuItem(
        value: value,
        child: Text(param.valueNames?[i] ?? value)
      )).toList() ?? [],
      initialValue: initialValue,
      afterLabelBuilder: afterLabelBuilder,
    );
  }
}

class _FieldList extends _FieldWidget {
  const _FieldList({
    super.key,
    required super.param,
    required super.folderParams,
    required super.formState,
  });

  @override
  Widget build(context) {
    return MegaFormFieldStringListChip(
      label: param.name,
      help: param.description,
      name: param.id,
      isEnabled: isEnabled,
      options: param.values?.mapIndexed((i, value) => MegaFormFieldStringListChipOption(
        value: value,
        text: param.valueNames?[i] ?? value,
      )).toList() ?? [],
      initialValue: (folderParams.apiParams[param.id] as String? ?? param.defaultStr).split(','),
      afterLabelBuilder: afterLabelBuilder,
    );
  }
}

class _FieldSwitchSize extends _FieldWidget {
  const _FieldSwitchSize({
    super.key,
    required super.param,
    required super.folderParams,
    required super.formState,
    required this.controller,
  });

  final MegaFormController controller;

  void swap() {
    var state = controller.formKey.currentState;
    if(state == null)
      return;
    var height = state.fields[ApiParams.height]?.value;
    var width = state.fields[ApiParams.width]?.value;
    if(height == null || width == null)
      return;
    state.fields[ApiParams.height]?.didChange(width);
    state.fields[ApiParams.width]?.didChange(height);
  }

  @override
  Widget build(context) {
    return MegaFormSettingContainer(
      label: '',
      child: ElevatedButton(
        onPressed: isEnabled ? swap : null,
        child: const Text('Swap'),
      ),
    );
  }
}
