// SPDX-License-Identifier: AGPL-3.0-only

import 'package:json_annotation/json_annotation.dart';

import '../../api/base_api.dart';

part 'list_models.g.dart';

// https://github.com/mcmonkeyprojects/SwarmUI/blob/master/docs/APIRoutes/ModelsAPI.md#http-route-apilistmodels

@JsonSerializable(fieldRename: .snake, createToJson: false)
class Model {
  String name = '';

  static Model fromJson(Map<String, dynamic> json) => _$ModelFromJson(json);
}

@JsonEnum(fieldRename: .snake)
enum ModelType {
  model('Stable-Diffusion'),
  lora('LoRA');

  const ModelType(this.jsonValue);

  final String jsonValue;
}

mixin ApiMethodListModels on BaseApi {
  static const listModelsMaxDepth = 5;

  Future<List<Model>> listModels(ModelType modelType) async {
    var json = await call('ListModels', {
      'path': '',
      'depth': listModelsMaxDepth,
      'subtype': modelType.jsonValue,
    });
    var files = json['files'] as List<dynamic>;
    var models = files.map((file) => Model.fromJson(file)).toList();
    return models;
  }
}
