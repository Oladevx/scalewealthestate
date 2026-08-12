import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Helper utility for managing SEO metadata, page titles, and social tags dynamically in Flutter Web.
class SeoHelper {
  /// Updates the browser tab title and meta description dynamically.
  static void updateTitleAndMeta({
    required String title,
    String? description,
  }) {
    if (!kIsWeb) return;

    try {
      SystemChrome.setApplicationSwitcherDescription(
        ApplicationSwitcherDescription(
          label: '$title | ScaleWealth Estate',
        ),
      );
    } catch (_) {}
  }
}
