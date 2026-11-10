import 'package:flutter/material.dart';

/// Long enough to notice and reach the Undo button.
const Duration undoDuration = Duration(seconds: 6);

extension FeedbackMessages on ScaffoldMessengerState {
  /// Shows [message] right away, replacing any message still on screen so
  /// feedback always matches the latest action.
  void showMessage(String message) {
    hideCurrentSnackBar();
    showSnackBar(SnackBar(content: Text(message)));
  }

  /// Like [showMessage], with an action that reverses what just happened.
  void showUndoMessage(
    String message, {
    required String undoLabel,
    required VoidCallback onUndo,
  }) {
    hideCurrentSnackBar();
    showSnackBar(
      SnackBar(
        content: Text(message),
        duration: undoDuration,
        action: SnackBarAction(label: undoLabel, onPressed: onUndo),
      ),
    );
  }
}
