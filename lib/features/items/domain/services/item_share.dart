/// Sends a piece of text through the device share sheet.
abstract interface class ItemShare {
  Future<void> share(String text);
}
