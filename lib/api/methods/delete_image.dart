// SPDX-License-Identifier: AGPL-3.0-only

import '../base_api.dart';

// https://github.com/mcmonkeyprojects/SwarmUI/blob/master/docs/APIRoutes/T2IAPI.md#http-route-apideleteimage

mixin ApiMethodDeleteImage on BaseApi {
  static const imagePrefixToDropBeforeDelete = 'View/local/';

  Future<void> deleteImage(String path) async {
    if(!path.startsWith(imagePrefixToDropBeforeDelete))
      throw Exception('Unsupported URL: $path');
    path = path.substring(imagePrefixToDropBeforeDelete.length);
    await call('DeleteImage', {
      'path': path,
    });
  }
}
