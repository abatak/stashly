import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// True on Apple platforms, where dialogs and controls should look native.
bool usesCupertino(BuildContext context) {
  final platform = Theme.of(context).platform;
  return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
}

/// A button for [AlertDialog.adaptive]: a native action on iOS, a Material
/// button elsewhere. [isDefault] marks the main action; [isDestructive]
/// marks actions that delete something.
class AdaptiveDialogAction extends StatelessWidget {
  const AdaptiveDialogAction({
    required this.onPressed,
    required this.child,
    this.isDefault = false,
    this.isDestructive = false,
    super.key,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final bool isDefault;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    if (usesCupertino(context)) {
      return CupertinoDialogAction(
        onPressed: onPressed,
        isDefaultAction: isDefault,
        isDestructiveAction: isDestructive,
        child: child,
      );
    }
    if (isDestructive) {
      final colors = Theme.of(context).colorScheme;
      return FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: colors.error,
          foregroundColor: colors.onError,
        ),
        onPressed: onPressed,
        child: child,
      );
    }
    if (isDefault) return FilledButton(onPressed: onPressed, child: child);
    return TextButton(onPressed: onPressed, child: child);
  }
}
