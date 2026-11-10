/// Whether an item is where Stashly says it is.
enum ItemStatus {
  inPlace('in_place'),
  lent('lent'),
  missing('missing');

  const ItemStatus(this.storageValue);

  /// Value stored in the database.
  final String storageValue;

  static ItemStatus parse(String? value) {
    for (final status in values) {
      if (status.storageValue == value) return status;
    }
    return ItemStatus.inPlace;
  }
}
