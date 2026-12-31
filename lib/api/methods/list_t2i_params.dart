// SPDX-License-Identifier: AGPL-3.0-only

import 'package:collection/collection.dart';
import 'package:json_annotation/json_annotation.dart';

import '../base_api.dart';

part 'list_t2i_params.g.dart';

// https://github.com/mcmonkeyprojects/SwarmUI/blob/master/docs/APIRoutes/T2IAPI.md#http-route-apilistt2iparams

@JsonEnum(fieldRename: .snake)
enum T2IParamType {
  unknown,
  boolean,
  decimal,
  dropdown,
  image,
  imageList,
  integer,
  list,
  model,
  text,
}

@JsonEnum(fieldRename: .snake)
enum T2IParamViewType {
  unknown,
  big,
  potSlider,
  prompt,
  seed,
  slider,
  small,
}

@JsonSerializable(fieldRename: .snake, createToJson: false)
class T2IParamGroup {
  String name = '';
  String id = '';
  bool toggles = true;
  bool open = false;
  double priority = 0.0;
  String description = '';
  bool advanced = false;

  static T2IParamGroup fromJson(Map<String, dynamic> json) => _$T2IParamGroupFromJson(json);
}

@JsonSerializable(fieldRename: .snake, createToJson: false)
class T2IParam {
  String name = '';
  String id = '';
  String description = '';

  @JsonKey(unknownEnumValue: T2IParamType.unknown)
  T2IParamType type = .unknown;

  @JsonKey(name: 'default', defaultValue: '')
  String defaultStr = '';

  double min = 0.0;
  double max = 0.0;
  double step = 1.0;

  List<String>? values;
  List<String>? valueNames;

  bool visible = true;
  bool advanced = false;
  String? featureFlag;
  bool toggleable = true;
  double priority = 0.0; // lower value - higher position

  String? group;

  @JsonKey(unknownEnumValue: T2IParamViewType.unknown)
  T2IParamViewType viewType = .unknown;

  static T2IParam fromJson(Map<String, dynamic> json) => _$T2IParamFromJson(json);
}

@JsonSerializable(fieldRename: .snake, createToJson: false)
class T2IParamModels {
  @JsonKey(name: 'Stable-Diffusion', defaultValue: [], fromJson: _fetchModels)
  List<String> stableDiffusion = [];
  @JsonKey(name: 'LoRA', defaultValue: [], fromJson: _fetchModels)
  List<String> lora = [];

  static T2IParamModels fromJson(Map<String, dynamic> json) => _$T2IParamModelsFromJson(json);

  static List<String> _fetchModels(List<dynamic> arr) {
    return arr.map((el) => (el as List<dynamic>).cast<String>().first).toList();
  }
}

@JsonSerializable(fieldRename: .snake, createToJson: false)
class T2IParams {
  List<T2IParam> list = [];
  List<T2IParamGroup> groups = [];
  T2IParamModels models = T2IParamModels();

  T2IParamGroup? groupForParam(T2IParam param) {
    var groupId = param.group;
    if(groupId == null)
      return null;
    var group = groups.firstWhereOrNull((g) => g.id == groupId);
    return group;
  }

  static T2IParams fromJson(Map<String, dynamic> json) => _$T2IParamsFromJson(json);
}

mixin ApiMethodListT2IParams on BaseApi {
  static const listModelsMaxDepth = 5;

  Future<T2IParams> listT2IParams() async {
    var json = await call('ListT2IParams', {});
    var params = T2IParams.fromJson(json);
    return params;
  }
}
