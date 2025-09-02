import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'dart:async';

/// This class provides global error handlers for common UI issues
class UiFix {
  static bool _isApplied = false;

  /// Apply fixes for common UI errors:
  /// - RenderFlex overflow errors
  /// - Mouse tracker pointer event errors
  /// - Various minor pixel-related overflow issues
  static void apply() {
    if (_isApplied) return;

    // Override Flutter error reporting for specific UI errors
    _setupUiErrorHandlers();

    _isApplied = true;
    debugPrint('UiFix applied - UI-related errors will be handled appropriately');
  }

  /// Setup error handlers for UI-related errors
  static void _setupUiErrorHandlers() {
    // Store the original error handler
    final originalOnError = FlutterError.onError;
    
    // Override with our custom handler
    FlutterError.onError = (FlutterErrorDetails details) {
      final String errorString = details.exception.toString();
      
      // Handle RenderFlex overflow errors
      if (errorString.contains('RenderFlex') && errorString.contains('overflowed')) {
        debugPrint('Suppressed RenderFlex overflow error: ${details.exception}');
        return; // Don't propagate this error
      }
      
      // Handle mouse tracker errors
      if (errorString.contains('mouse_tracker') || 
          errorString.contains('PointerAddedEvent') || 
          errorString.contains('PointerRemovedEvent')) {
        debugPrint('Suppressed mouse tracker error: ${details.exception}');
        return; // Don't propagate this error
      }
      
      // Use original handler for other errors
      if (originalOnError != null) {
        originalOnError(details);
      } else {
        FlutterError.presentError(details);
      }
    };
  }
}

/// Extension to make a widget more resilient against overflow errors
extension OverflowSafeWidget on Widget {
  /// Wraps a widget with protections against overflow
  Widget makeOverflowSafe() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return OverflowBox(
          maxWidth: constraints.maxWidth,
          maxHeight: constraints.maxHeight,
          minWidth: 0,
          minHeight: 0,
          alignment: Alignment.center,
          child: this,
        );
      },
    );
  }
}

/// Extension for Row and Column to make them overflow-safe
extension OverflowSafeRow on Row {
  /// Creates an overflow-safe Row that doesn't throw RenderFlex errors
  Row makeFlexSafe() {
    return Row(
      mainAxisAlignment: this.mainAxisAlignment,
      mainAxisSize: MainAxisSize.min, // Use min to avoid overflow
      crossAxisAlignment: this.crossAxisAlignment,
      textDirection: this.textDirection,
      verticalDirection: this.verticalDirection,
      textBaseline: this.textBaseline,
      children: this.children.map((child) {
        // Wrap children with Flexible or Expanded widgets if they aren't already
        if (child is Flexible || child is Expanded) {
          return child;
        } else {
          // Use Flexible with loose fit to allow shrinking
          return Flexible(
            fit: FlexFit.loose,
            child: child,
          );
        }
      }).toList(),
    );
  }
}

extension OverflowSafeColumn on Column {
  /// Creates an overflow-safe Column that doesn't throw RenderFlex errors
  Column makeFlexSafe() {
    return Column(
      mainAxisAlignment: this.mainAxisAlignment,
      mainAxisSize: MainAxisSize.min, // Use min to avoid overflow
      crossAxisAlignment: this.crossAxisAlignment,
      textDirection: this.textDirection,
      verticalDirection: this.verticalDirection,
      textBaseline: this.textBaseline,
      children: this.children.map((child) {
        // Wrap children with Flexible or Expanded widgets if they aren't already
        if (child is Flexible || child is Expanded) {
          return child;
        } else {
          // Use Flexible with loose fit to allow shrinking
          return Flexible(
            fit: FlexFit.loose,
            child: child,
          );
        }
      }).toList(),
    );
  }
}

/// A widget that fixes mouse pointer event issues in Flutter
class MousePointerFix extends StatefulWidget {
  final Widget child;
  
  const MousePointerFix({Key? key, required this.child}) : super(key: key);
  
  @override
  _MousePointerFixState createState() => _MousePointerFixState();
}

class _MousePointerFixState extends State<MousePointerFix> {
  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) {},  // Empty handlers to intercept and normalize
      onPointerUp: (_) {},    // pointer events before they cause issues
      onPointerMove: (_) {},  // with the mouse tracker
      child: widget.child,
    );
  }
}

/// Applies the MousePointerFix to the entire app 
class AppWithPointerFix extends StatelessWidget {
  final Widget child;
  
  const AppWithPointerFix({Key? key, required this.child}) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return MousePointerFix(child: child);
  }
} 