import 'package:flutter/widgets.dart';

/// Lavender Soft UI radius system.
class AppRadius {
  AppRadius._();

  /// Large cards.
  static const double largeCard = 24.0;

  /// Standard cards.
  static const double card = 18.0;

  /// Input fields.
  static const double input = 12.0;

  /// Buttons.
  static const double button = 24.0;

  /// Pills and badges.
  static const double pill = 100.0;

  /// Icon containers.
  static const double iconContainer = 16.0;

  static BorderRadius get cardRadius => BorderRadius.circular(card);
  static BorderRadius get largeCardRadius => BorderRadius.circular(largeCard);
  static BorderRadius get inputRadius => BorderRadius.circular(input);
  static BorderRadius get buttonRadius => BorderRadius.circular(button);
  static BorderRadius get pillRadius => BorderRadius.circular(pill);
  static BorderRadius get iconContainerRadius =>
      BorderRadius.circular(iconContainer);
}
