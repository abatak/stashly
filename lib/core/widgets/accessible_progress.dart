import 'package:flutter/material.dart';

/// Progress that screen readers can name, instead of an unlabeled spinner.
class AccessibleProgress extends StatelessWidget {
  const AccessibleProgress({this.label = 'Loading', super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: const Center(child: CircularProgressIndicator.adaptive()),
    );
  }
}
