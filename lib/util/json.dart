// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:convert';
import 'dart:typed_data';

import 'package:freezed_annotation/freezed_annotation.dart';

class Uint8ListToStringConverter implements JsonConverter<Uint8List, String> {
  const Uint8ListToStringConverter();

  @override
  Uint8List fromJson(String json) {
    return .fromList(base64Decode(json));
  }

  @override
  String toJson(Uint8List bytes) {
    return base64Encode(bytes);
  }
}
