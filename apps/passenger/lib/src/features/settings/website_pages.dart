import 'package:flutter/widgets.dart';
import 'package:passenger/src/core/config/env_config.dart';
import 'package:shared_pages/shared_pages.dart';

Future<void> openWebsitePage(BuildContext context, AppWebsitePage page) =>
    openAppWebsitePage(context, page: page, website: EnvConfig.websiteUri);
