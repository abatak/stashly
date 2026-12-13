import 'dart:developer' as developer;

import 'package:flutter/services.dart';

import 'photo_labeler.dart';

/// [PhotoLabeler] backed by the platform: Google ML Kit image labeling on
/// Android (bundled model) and Apple's Vision image classifier on iOS.
/// Both run on the device; the photo never leaves it.
class DevicePhotoLabeler implements PhotoLabeler {
  DevicePhotoLabeler([MethodChannel? channel])
    : _channel = channel ?? const MethodChannel('stashly/photo_labels');

  final MethodChannel _channel;

  /// Labels that describe the scene or material rather than the thing.
  static const Set<String> _generic = {
    'room',
    'interior',
    'indoor',
    'outdoor',
    'floor',
    'wall',
    'flooring',
    'pattern',
    'close-up',
    'material',
    'font',
    'text',
    'rectangle',
    'circle',
    'darkness',
    'light',
    'sky',
    'structure',
    'wood processed',
    'wood',
    'textile',
    'plastic',
    'metal',
    'paper',
    'surface',
    'table',
    'furniture',
    'shelf',
    'desk',
    'hand',
    'finger',
    'people',
    'person',
    'adult',
    'machine',
    'tool',
    'container',
    'object',
    'product',
  };

  @override
  Future<List<String>> suggestNames(String imagePath) async {
    try {
      final raw = await _channel.invokeListMethod<Object?>('label', {
        'path': imagePath,
      });
      return pickSuggestions(raw ?? const []);
    } on Object catch (error) {
      // Suggestions are a convenience; any failure just means none.
      developer.log(
        'Photo labels unavailable (${error.runtimeType})',
        name: 'PhotoLabeler',
      );
      return const [];
    }
  }

  /// Turns the platform's labels into short names: generic scene words
  /// are skipped, "musical_instrument" becomes "Musical instrument" and
  /// duplicates are removed. Visible for testing.
  static List<String> pickSuggestions(List<Object?> raw) {
    final scored = <(String, double)>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final label = entry['label'];
      final confidence = entry['confidence'];
      if (label is! String || confidence is! num) continue;
      final words = label.replaceAll('_', ' ').trim().toLowerCase();
      if (words.isEmpty || _generic.contains(words)) continue;
      scored.add((words, confidence.toDouble()));
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    final names = <String>[];
    for (final (words, _) in scored) {
      final name = words[0].toUpperCase() + words.substring(1);
      if (!names.contains(name)) names.add(name);
      if (names.length == PhotoLabeler.maxSuggestions) break;
    }
    return names;
  }
}
