import 'package:flutter/widgets.dart';

/// Where the pager is, in pages (fractional while swiping).
double onboardingPage(PageController controller) {
  if (!controller.hasClients || !controller.position.haveDimensions) {
    return controller.initialPage.toDouble();
  }
  return controller.page ?? controller.initialPage.toDouble();
}

/// How far page [index] is from the centre: 0 when shown, -1 or 1 when a
/// full page away.
double onboardingOffset(PageController controller, int index) {
  return (onboardingPage(controller) - index).clamp(-1.0, 1.0);
}
