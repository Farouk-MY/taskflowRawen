import 'package:flutter/material.dart';

class AppColors {
  // Brand - Modern Indigo & Violet
  static const Color primary = Color(0xFF6366F1); // Indigo
  static const Color secondary = Color.fromARGB(255, 76, 0, 255); // Violet
  static const Color accent = Color(0xFFF43F5E); // Rose

  // Gradients
  static const List<Color> primaryGradient = [Color(0xFF6366F1), Color(0xFF8B5CF6)];
  static const List<Color> accentGradient = [Color(0xFFF43F5E), Color(0xFFFB7185)];

  // Status colors - Softer tones
  static const Color todo = Color(0xFF94A3B8);
  static const Color inProgress = Color(0xFFF59E0B);
  static const Color done = Color(0xFF10B981);

  // Priority colors
  static const Color priorityLow = Color(0xFF34D399);
  static const Color priorityMedium = Color(0xFFFBBF24);
  static const Color priorityHigh = Color(0xFFFB7185);

  // Project palette (Modern & Vibrant)
  static const List<Color> projectColors = [
    Color(0xFF6366F1), // Indigo
    Color(0xFF8B5CF6), // Violet
    Color(0xFFEC4899), // Pink
    Color(0xFFEF4444), // Red
    Color(0xFFF97316), // Orange
    Color(0xFFF59E0B), // Amber
    Color(0xFF10B981), // Emerald
    Color(0xFF06B6D4), // Cyan
    Color(0xFF3B82F6), // Blue
    Color(0xFF64748B), // Slate
  ];

  static const Color surface = Color(0xFFF8FAFC);
  static const Color surfaceDark = Color(0xFF0F172A);
  static const Color cardDark = Color(0xFF1E293B);
  static const Color glassWhite = Color(0xCCFFFFFF);
  static const Color glassBlack = Color(0xCC1E293B);
}
