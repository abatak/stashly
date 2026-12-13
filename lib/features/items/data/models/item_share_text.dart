/// Plain-text summary of an item for the system share sheet.
String formatItemShareText({
  required String name,
  required String locationPath,
  String? notes,
  Iterable<String> tagNames = const [],
  String locationLabel = 'Location:',
  String notesLabel = 'Notes:',
}) {
  final buffer = StringBuffer(name);
  final tags = [
    for (final tag in tagNames)
      if (tag.trim().isNotEmpty) tag.trim(),
  ];
  if (tags.isNotEmpty) {
    buffer
      ..writeln()
      ..write(tags.map((tag) => '#$tag').join(' '));
  }
  buffer
    ..writeln()
    ..writeln()
    ..writeln(locationLabel)
    ..write(locationPath);
  final trimmedNotes = notes?.trim();
  if (trimmedNotes != null && trimmedNotes.isNotEmpty) {
    buffer
      ..writeln()
      ..writeln()
      ..writeln(notesLabel)
      ..write(trimmedNotes);
  }
  return buffer.toString();
}
