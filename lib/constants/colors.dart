import 'package:flutter/material.dart';

// App Color Scheme - Modern Purple/Indigo Theme
class AppColors {
  // Primary colors
  static const primary = Color(0xFF6366F1);      // Indigo
  static const secondary = Color(0xFF8B5CF6);    // Purple
  static const tertiary = Color(0xFF06B6D4);     // Cyan accent
  
  // Backgrounds
  static const scaffoldBg = Color(0xFF0F0F0F);   // Almost black
  static const cardBg = Color(0xFF1A1A1A);       // Dark grey
  static const surfaceBg = Color(0xFF2A2A2A);    // Medium grey
  
  // Text
  static const textPrimary = Colors.white;
  static const textSecondary = Color(0xFF9CA3AF); // Grey
  
  // Accents
  static const success = Color(0xFF10B981);      // Green
  static const warning = Color(0xFFF59E0B);      // Orange
  static const error = Color(0xFFEF4444);        // Red
  static const info = Color(0xFF3B82F6);         // Blue
  
  // Gradients
  static const gradientStart = Color(0xFF6366F1);
  static const gradientEnd = Color(0xFF8B5CF6);
  
  static LinearGradient get primaryGradient => LinearGradient(
    colors: [gradientStart, gradientEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
