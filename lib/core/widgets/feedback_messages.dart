import 'package:flutter/material.dart';

extension FeedbackMessages on ScaffoldMessengerState {
  /// Shows [message] right away, replacing any message still on screen so
  /// feedback always matches the latest action.
  void showMessage(String message) {
    hideCurrentSnackBar();
    showSnackBar(SnackBar(content: Text(message)));
  }
}
