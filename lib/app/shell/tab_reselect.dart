import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../core/utils/app_accessibility.dart';
import '../../core/theme/app_spacing.dart';

/// Tells the tabs that the user tapped the tab that is already open.
class TabReselect extends ChangeNotifier {
  int? _tab;

  /// The tab tapped last.
  int? get tab => _tab;

  void reselect(int tab) {
    _tab = tab;
    notifyListeners();
  }
}

/// Scrolls the first screen of a tab back to the top when its open tab is
/// tapped again, like native tab bars. Uses the route's primary scroll
/// controller, which the screen's vertical list attaches to.
class ScrollToTopOnReselect extends StatefulWidget {
  const ScrollToTopOnReselect({
    required this.tab,
    required this.child,
    super.key,
  });

  final int tab;
  final Widget child;

  @override
  State<ScrollToTopOnReselect> createState() => _ScrollToTopOnReselectState();
}

class _ScrollToTopOnReselectState extends State<ScrollToTopOnReselect> {
  TabReselect? _reselect;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reselect = context.read<TabReselect?>();
    if (identical(reselect, _reselect)) return;
    _reselect?.removeListener(_onReselect);
    _reselect = reselect?..addListener(_onReselect);
  }

  @override
  void dispose() {
    _reselect?.removeListener(_onReselect);
    super.dispose();
  }

  void _onReselect() {
    if (_reselect?.tab != widget.tab) return;
    // A screen pushed on top: the tab first goes back to this one.
    if (!(ModalRoute.isCurrentOf(context) ?? true)) return;
    final controller = PrimaryScrollController.maybeOf(context);
    if (controller == null || controller.positions.length != 1) return;
    if (controller.offset <= 0) return;
    final duration = motionAware(context, AppSpacing.scrollToTop);
    if (duration == Duration.zero) {
      controller.jumpTo(0);
      return;
    }
    controller.animateTo(0, duration: duration, curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
