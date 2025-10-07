import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Track the type of currently focused element
enum FocusType { button, textField, none }

mixin KeyboardNavigationMixin<T extends StatefulWidget> on State<T> {
  // Focus management
  final FocusNode mainFocusNode = FocusNode();
  final List<FocusNode> buttonFocusNodes = [];
  final List<FocusNode> textFieldFocusNodes = [];
  int currentFocusIndex = -1;
  FocusType currentFocusType = FocusType.none;

  /// Initialize focus nodes for buttons and text fields
  void initializeKeyboardNavigation({
    required int buttonCount,
    int textFieldCount = 0,
  }) {
    // Initialize button focus nodes
    buttonFocusNodes.clear();
    for (int i = 0; i < buttonCount; i++) {
      buttonFocusNodes.add(FocusNode());
    }

    // Initialize text field focus nodes
    textFieldFocusNodes.clear();
    for (int i = 0; i < textFieldCount; i++) {
      textFieldFocusNodes.add(FocusNode());
    }
  }

  /// Dispose all focus nodes
  void disposeKeyboardNavigation() {
    mainFocusNode.dispose();
    for (final focusNode in buttonFocusNodes) {
      focusNode.dispose();
    }
    for (final focusNode in textFieldFocusNodes) {
      focusNode.dispose();
    }
  }

  /// Handle keyboard events
  void handleKeyPress(RawKeyEvent event) {
    if (event is RawKeyDownEvent) {
      switch (event.logicalKey) {
        case LogicalKeyboardKey.arrowDown:
          moveFocusDown();
          break;
        case LogicalKeyboardKey.arrowUp:
          moveFocusUp();
          break;
        case LogicalKeyboardKey.enter:
        case LogicalKeyboardKey.numpadEnter:
          activateFocusedElement();
          break;
        case LogicalKeyboardKey.tab:
          if (event.isShiftPressed) {
            moveFocusUp();
          } else {
            moveFocusDown();
          }
          break;
        case LogicalKeyboardKey.escape:
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          }
          break;
      }
    }
  }

  /// Move focus to the next element
  void moveFocusDown() {
    final totalElements = buttonFocusNodes.length + textFieldFocusNodes.length;

    if (totalElements == 0) return;

    if (currentFocusIndex < totalElements - 1) {
      setState(() {
        currentFocusIndex++;
        _requestFocusForIndex(currentFocusIndex);
      });
    } else {
      // Wrap around to the first element
      setState(() {
        currentFocusIndex = 0;
        _requestFocusForIndex(currentFocusIndex);
      });
    }
  }

  /// Move focus to the previous element
  void moveFocusUp() {
    final totalElements = buttonFocusNodes.length + textFieldFocusNodes.length;

    if (totalElements == 0) return;

    if (currentFocusIndex > 0) {
      setState(() {
        currentFocusIndex--;
        _requestFocusForIndex(currentFocusIndex);
      });
    } else if (currentFocusIndex == -1 && totalElements > 0) {
      // Start from the first element
      setState(() {
        currentFocusIndex = 0;
        _requestFocusForIndex(currentFocusIndex);
      });
    } else {
      // Wrap around to the last element
      setState(() {
        currentFocusIndex = totalElements - 1;
        _requestFocusForIndex(currentFocusIndex);
      });
    }
  }

  /// Request focus for the element at the given index
  void _requestFocusForIndex(int index) {
    if (index < textFieldFocusNodes.length) {
      // Focus on text field
      currentFocusType = FocusType.textField;
      textFieldFocusNodes[index].requestFocus();
    } else {
      // Focus on button
      final buttonIndex = index - textFieldFocusNodes.length;
      if (buttonIndex < buttonFocusNodes.length) {
        currentFocusType = FocusType.button;
        buttonFocusNodes[buttonIndex].requestFocus();
      }
    }
  }

  /// Activate the currently focused element
  void activateFocusedElement() {
    if (currentFocusIndex >= 0) {
      if (currentFocusType == FocusType.button) {
        final buttonIndex = currentFocusIndex - textFieldFocusNodes.length;
        if (buttonIndex >= 0 && buttonIndex < buttonFocusNodes.length) {
          onButtonActivated(buttonIndex);
        }
      } else if (currentFocusType == FocusType.textField) {
        if (currentFocusIndex < textFieldFocusNodes.length) {
          onTextFieldActivated(currentFocusIndex);
        }
      }
    }
  }

  /// Override this method to handle button activation
  void onButtonActivated(int buttonIndex) {
    // Default implementation - override in your screen
  }

  /// Override this method to handle text field activation
  void onTextFieldActivated(int textFieldIndex) {
    // Default implementation - can be used to move to next field or submit form
    moveFocusDown();
  }

  /// Wrap content with keyboard listener
  Widget buildKeyboardNavigationWrapper({
    required Widget child,
  }) {
    return RawKeyboardListener(
      focusNode: mainFocusNode,
      onKey: handleKeyPress,
      child: child,
    );
  }

  /// Build a focused button with visual feedback
  Widget buildFocusedButton({
    required int index,
    required Widget child,
    VoidCallback? onPressed,
    EdgeInsets? margin,
  }) {
    if (index >= buttonFocusNodes.length) {
      return child;
    }

    return Focus(
      focusNode: buttonFocusNodes[index],
      child: Builder(
        builder: (context) {
          final bool isFocused = Focus.of(context).hasFocus;
          return Container(
            margin: margin,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: isFocused
                  ? Border.all(color: Colors.blue.shade500, width: 2)
                  : null,
            ),
            child: child,
          );
        },
      ),
    );
  }

  /// Build a focused text field with visual feedback
  Widget buildFocusedTextField({
    required int index,
    required Widget child,
    EdgeInsets? margin,
  }) {
    if (index >= textFieldFocusNodes.length) {
      return child;
    }

    return Container(
      margin: margin,
      child: Focus(
        focusNode: textFieldFocusNodes[index],
        child: Builder(
          builder: (context) {
            final bool isFocused = Focus.of(context).hasFocus;
            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: isFocused
                    ? Border.all(color: Colors.blue.shade500, width: 2)
                    : null,
              ),
              child: child,
            );
          },
        ),
      ),
    );
  }

  /// Set focus to a specific element
  void setFocus(int index) {
    setState(() {
      currentFocusIndex = index;
      _requestFocusForIndex(index);
    });
  }

  /// Clear all focus
  void clearFocus() {
    setState(() {
      currentFocusIndex = -1;
      currentFocusType = FocusType.none;
      FocusScope.of(context).unfocus();
    });
  }

  /// Check if an element is currently focused
  bool isElementFocused(int index) {
    return currentFocusIndex == index;
  }
}
