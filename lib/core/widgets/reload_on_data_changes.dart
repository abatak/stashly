import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../services/data_changes.dart';

/// Calls [onChanged] whenever [DataChanges] fires while [child] is shown.
class ReloadOnDataChanges extends StatefulWidget {
  const ReloadOnDataChanges({
    required this.onChanged,
    required this.child,
    super.key,
  });

  final void Function(BuildContext context) onChanged;
  final Widget child;

  @override
  State<ReloadOnDataChanges> createState() => _ReloadOnDataChangesState();
}

class _ReloadOnDataChangesState extends State<ReloadOnDataChanges> {
  DataChanges? _changes;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final changes = context.read<DataChanges>();
    if (identical(changes, _changes)) return;
    _changes?.removeListener(_reload);
    _changes = changes..addListener(_reload);
  }

  void _reload() {
    if (mounted) widget.onChanged(context);
  }

  @override
  void dispose() {
    _changes?.removeListener(_reload);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
