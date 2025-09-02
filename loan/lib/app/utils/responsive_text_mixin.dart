import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'text_size_helper.dart';

/// A mixin that provides responsive text widgets for different languages
mixin ResponsiveTextMixin {
  /// Get a Text widget that automatically adjusts size based on language
  Widget getResponsiveText(
    String text, {
    TextStyle? style,
    TextAlign? textAlign,
    int? maxLines,
    TextOverflow? overflow,
  }) {
    return TextSizeHelper.getOverflowResistantText(
      text,
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
  
  /// Get a translated Text widget with automatic size adjustment
  Widget getTranslatedText(
    String key, {
    TextStyle? style,
    TextAlign? textAlign,
    int? maxLines,
    TextOverflow? overflow,
  }) {
    return TextSizeHelper.getOverflowResistantText(
      key.tr,
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
  
  /// Get an AppBar title with proper sizing for the current language
  PreferredSizeWidget getResponsiveAppBar(
    String titleKey, {
    List<Widget>? actions,
    Widget? leading,
    bool centerTitle = true,
    Color? backgroundColor,
    double? elevation,
  }) {
    return AppBar(
      title: TextSizeHelper.getOverflowResistantText(titleKey.tr),
      centerTitle: centerTitle,
      actions: actions,
      leading: leading,
      backgroundColor: backgroundColor,
      elevation: elevation,
    );
  }
  
  /// Get a button with text that will properly size for the current language
  Widget getResponsiveButton(
    String textKey, {
    required VoidCallback onPressed,
    Color? backgroundColor,
    Color? foregroundColor,
    double? width,
    double height = 50,
    BorderRadius? borderRadius,
    bool isOutlined = false,
    EdgeInsets? padding,
  }) {
    final button = isOutlined
        ? OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              padding: padding,
              side: BorderSide(
                color: backgroundColor ?? const Color(0xFF2D5FC8),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: borderRadius ?? BorderRadius.circular(12),
              ),
            ),
            child: TextSizeHelper.getOverflowResistantText(
              textKey.tr,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: backgroundColor ?? const Color(0xFF2D5FC8),
              ),
            ),
          )
        : ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              padding: padding,
              backgroundColor: backgroundColor ?? const Color(0xFF2D5FC8),
              foregroundColor: foregroundColor ?? Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: borderRadius ?? BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: TextSizeHelper.getOverflowResistantText(
              textKey.tr,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: foregroundColor ?? Colors.white,
              ),
            ),
          );
          
    if (width != null) {
      return SizedBox(width: width, height: height, child: button);
    }
    return button;
  }
} 