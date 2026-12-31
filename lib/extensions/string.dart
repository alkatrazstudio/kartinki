// SPDX-License-Identifier: AGPL-3.0-only

extension StringExtension on String {
  String withZWS() {
    var result = replaceAllMapped(RegExp('.'), (m) => '${m.group(0)}\u200B');
    return result;
  }
}
