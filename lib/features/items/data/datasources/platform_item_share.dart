import 'package:share_plus/share_plus.dart';

import 'item_share.dart';

class PlatformItemShare implements ItemShare {
  @override
  Future<void> share(String text) {
    return SharePlus.instance.share(ShareParams(text: text));
  }
}
