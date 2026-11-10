import 'package:flutter/widgets.dart';

import '../theme/app_spacing.dart';

/// Padding for a scrolling page body.
///
/// Setting explicit padding on a scroll view turns off its automatic safe
/// area padding, so the bottom inset (home indicator, gesture bar) is added
/// back here. [bottomExtra] leaves room for a floating button.
EdgeInsets pageScrollPadding(
  BuildContext context, {
  double horizontal = AppSpacing.md,
  double top = AppSpacing.md,
  double bottom = AppSpacing.md,
  double bottomExtra = 0,
}) {
  return EdgeInsets.fromLTRB(
    horizontal,
    top,
    horizontal,
    bottom + bottomExtra + MediaQuery.paddingOf(context).bottom,
  );
}
