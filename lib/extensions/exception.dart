// SPDX-License-Identifier: AGPL-3.0-only

extension ExceptionMessage on Exception {
  String get message => toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
}
