import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TextSizeHelper {
  // Scale factor for different languages (reduce text size for languages with longer words)
  static const Map<String, double> languageScaleFactors = {
    'en': 1.0,   // English (base size)
    'hi': 0.9,   // Hindi
    'ml': 0.85,  // Malayalam (smaller due to longer words)
    'ta': 0.85,  // Tamil (smaller due to longer words)
    'auto': 1.0, // Default for auto
  };
  
  /// Get the scaled font size for the current language
  static double getScaledFontSize(double baseFontSize) {
    final currentLocale = Get.locale?.languageCode ?? 'en';
    final scaleFactor = languageScaleFactors[currentLocale] ?? 1.0;
    return baseFontSize * scaleFactor;
  }
  
  /// Get a TextStyle with font size scaled for the current language
  static TextStyle getScaledTextStyle({
    required double fontSize,
    FontWeight? fontWeight,
    Color? color,
    TextDecoration? decoration,
    double? height,
    String? fontFamily,
  }) {
    return TextStyle(
      fontSize: getScaledFontSize(fontSize),
      fontWeight: fontWeight,
      color: color,
      decoration: decoration,
      height: height,
      fontFamily: fontFamily,
    );
  }
  
  /// Helper method for responsive text that scales both for language and screen size
  static TextStyle getResponsiveTextStyle({
    required BuildContext context,
    required double fontSize,
    FontWeight? fontWeight,
    Color? color,
    TextDecoration? decoration,
    double? height,
    String? fontFamily,
  }) {
    // Get screen width to calculate responsive size
    final screenWidth = MediaQuery.of(context).size.width;
    final baseScale = screenWidth / 375.0; // Using iPhone 8 width as baseline
    
    // Scale for both screen size and language
    final languageScale = getScaledFontSize(1.0);
    final finalFontSize = fontSize * baseScale * languageScale;
    
    return TextStyle(
      fontSize: finalFontSize,
      fontWeight: fontWeight,
      color: color,
      decoration: decoration,
      height: height,
      fontFamily: fontFamily,
    );
  }
  
  /// Get an overflow-resistant text widget by automatically scaling
  static Widget getOverflowResistantText(
    String text, {
    TextStyle? style,
    TextAlign? textAlign,
    int? maxLines,
    TextOverflow? overflow = TextOverflow.ellipsis,
  }) {
    // Starting font size from the provided style or default
    final startingSize = style?.fontSize ?? 14.0;
    final currentLocale = Get.locale?.languageCode ?? 'en';
    final scaleFactor = languageScaleFactors[currentLocale] ?? 1.0;
    
    return Text(
      text,
      style: style?.copyWith(fontSize: startingSize * scaleFactor),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
} 