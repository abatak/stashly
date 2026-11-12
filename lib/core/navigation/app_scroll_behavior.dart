import 'package:flutter/material.dart';

/// Scrolling for the whole app: platform physics as usual, and dragging a
/// list closes the keyboard, so results under it can be reached.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollViewKeyboardDismissBehavior getKeyboardDismissBehavior(
    BuildContext context,
  ) => ScrollViewKeyboardDismissBehavior.onDrag;
}
