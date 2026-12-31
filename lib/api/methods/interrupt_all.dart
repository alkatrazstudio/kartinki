// SPDX-License-Identifier: AGPL-3.0-only

import '../../api/base_api.dart';

// https://github.com/mcmonkeyprojects/SwarmUI/blob/master/docs/APIRoutes/BasicAPIFeatures.md#http-route-apiinterruptall

mixin ApiMethodInterruptAll on BaseApi {
  Future<void> interruptAll() async {
    await call('InterruptAll', {});
  }
}
