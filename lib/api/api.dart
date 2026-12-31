// SPDX-License-Identifier: AGPL-3.0-only

import '../api/base_api.dart';
import 'methods/delete_image.dart';
import 'methods/generate_text_2_image.dart';
import 'methods/interrupt_all.dart';
import 'methods/list_models.dart';
import 'methods/list_t2i_params.dart';

class Api extends BaseApi with
  ApiMethodListModels,
  ApiMethodGenerateText2Image,
  ApiMethodInterruptAll,
  ApiMethodListT2IParams,
  ApiMethodDeleteImage
{
}

final api = Api();
