// SPDX-License-Identifier: AGPL-3.0-only

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

extension ValueListenableEx<T> on ValueListenable<T> {
  Widget builder(Widget Function(T value) builder) {
    return ValueListenableBuilder(
      valueListenable: this,
      builder: (context, value, child) {
        return builder(value);
      },
    );
  }
}
