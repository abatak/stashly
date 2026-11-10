import 'package:flutter/foundation.dart';

/// App-wide signal that stored data changed outside the screen showing it,
/// for example an undo from a snackbar after its page closed, or a restored
/// backup. Screens listen and reload.
class DataChanges extends ChangeNotifier {
  void changed() => notifyListeners();
}
