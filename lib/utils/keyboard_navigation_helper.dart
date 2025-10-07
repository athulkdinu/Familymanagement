import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Helper class for adding keyboard navigation to any screen
class KeyboardNavigationHelper {
  final List<FocusNode> _buttonFocusNodes = [];
  final List<FocusNode> _textFieldFocusNodes = [];
  late final FocusNode _mainFocusNode;
  int _currentFocusIndex = -1;
  bool _isInTextField = false;
  bool _isDisposed = false;

  KeyboardNavigationHelper() {
    _mainFocusNode = FocusNode();
  }

  /// Initialize the helper with the number of buttons and text fields
  void initialize({required int buttonCount, int textFieldCount = 0}) {
    // Clear existing button and text field nodes only
    _disposeChildNodes();

    // Create button focus nodes
    for (int i = 0; i < buttonCount; i++) {
      _buttonFocusNodes.add(FocusNode());
    }

    // Create text field focus nodes
    for (int i = 0; i < textFieldCount; i++) {
      _textFieldFocusNodes.add(FocusNode());
    }
  }

  /// Dispose only child focus nodes (buttons and text fields)
  void _disposeChildNodes() {
    for (final node in _buttonFocusNodes) {
      if (!node.hasFocus) {
        node.dispose();
      }
    }
    for (final node in _textFieldFocusNodes) {
      if (!node.hasFocus) {
        node.dispose();
      }
    }
    _buttonFocusNodes.clear();
    _textFieldFocusNodes.clear();
  }

  /// Dispose all focus nodes
  void dispose() {
    if (_isDisposed) return;

    _disposeChildNodes();

    if (!_mainFocusNode.hasFocus) {
      _mainFocusNode.dispose();
    }

    _isDisposed = true;
  }

  /// Get focus node for a text field
  FocusNode? getTextFieldFocusNode(int index) {
    if (_isDisposed || index >= _textFieldFocusNodes.length) {
      return null;
    }
    return _textFieldFocusNodes[index];
  }

  /// Get focus node for a button
  FocusNode? getButtonFocusNode(int index) {
    if (_isDisposed || index >= _buttonFocusNodes.length) {
      return null;
    }
    return _buttonFocusNodes[index];
  }

  /// Handle keyboard events
  void handleKeyPress(
    RawKeyEvent event, {
    Function(int)? onButtonActivated,
    Function(int)? onTextFieldActivated,
    VoidCallback? onEscape,
  }) {
    if (_isDisposed) return;

    if (event is RawKeyDownEvent) {
      switch (event.logicalKey) {
        case LogicalKeyboardKey.arrowDown:
          _moveFocusDown();
          break;
        case LogicalKeyboardKey.arrowUp:
          _moveFocusUp();
          break;
        case LogicalKeyboardKey.enter:
        case LogicalKeyboardKey.numpadEnter:
          _activateCurrentElement(onButtonActivated, onTextFieldActivated);
          break;
        case LogicalKeyboardKey.tab:
          if (event.isShiftPressed) {
            _moveFocusUp();
          } else {
            _moveFocusDown();
          }
          break;
        case LogicalKeyboardKey.escape:
          onEscape?.call();
          break;
      }
    }
  }

  /// Move focus to the next element
  void _moveFocusDown() {
    if (_isDisposed) return;

    final totalElements =
        _textFieldFocusNodes.length + _buttonFocusNodes.length;
    if (totalElements == 0) return;

    if (_currentFocusIndex < totalElements - 1) {
      _currentFocusIndex++;
    } else {
      _currentFocusIndex = 0;
    }
    _requestFocus();
  }

  /// Move focus to the previous element
  void _moveFocusUp() {
    if (_isDisposed) return;

    final totalElements =
        _textFieldFocusNodes.length + _buttonFocusNodes.length;
    if (totalElements == 0) return;

    if (_currentFocusIndex > 0) {
      _currentFocusIndex--;
    } else if (_currentFocusIndex == -1) {
      _currentFocusIndex = 0;
    } else {
      _currentFocusIndex = totalElements - 1;
    }
    _requestFocus();
  }

  /// Request focus for the current index
  void _requestFocus() {
    if (_isDisposed) return;

    if (_currentFocusIndex < _textFieldFocusNodes.length) {
      // Focus on text field
      _isInTextField = true;
      if (_currentFocusIndex < _textFieldFocusNodes.length) {
        _textFieldFocusNodes[_currentFocusIndex].requestFocus();
      }
    } else {
      // Focus on button
      _isInTextField = false;
      final buttonIndex = _currentFocusIndex - _textFieldFocusNodes.length;
      if (buttonIndex < _buttonFocusNodes.length) {
        _buttonFocusNodes[buttonIndex].requestFocus();
      }
    }
  }

  /// Activate the currently focused element
  void _activateCurrentElement(
    Function(int)? onButtonActivated,
    Function(int)? onTextFieldActivated,
  ) {
    if (_isDisposed) return;

    if (_currentFocusIndex >= 0) {
      if (_isInTextField) {
        onTextFieldActivated?.call(_currentFocusIndex);
      } else {
        final buttonIndex = _currentFocusIndex - _textFieldFocusNodes.length;
        if (buttonIndex >= 0) {
          onButtonActivated?.call(buttonIndex);
        }
      }
    }
  }

  /// Wrap content with keyboard listener
  Widget wrapWithKeyboardListener({
    required Widget child,
    Function(int)? onButtonActivated,
    Function(int)? onTextFieldActivated,
    VoidCallback? onEscape,
  }) {
    if (_isDisposed) return child;

    return RawKeyboardListener(
      focusNode: _mainFocusNode,
      onKey: (event) => handleKeyPress(
        event,
        onButtonActivated: onButtonActivated,
        onTextFieldActivated: onTextFieldActivated,
        onEscape: onEscape,
      ),
      child: child,
    );
  }

  /// Build a button with focus support and visual feedback
  Widget buildFocusedButton({
    required int index,
    required Widget child,
    VoidCallback? onPressed,
  }) {
    if (_isDisposed || index >= _buttonFocusNodes.length) return child;

    return Focus(
      focusNode: _buttonFocusNodes[index],
      child: Builder(
        builder: (context) {
          final isFocused = Focus.of(context).hasFocus;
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
    );
  }

  /// Check if an element is currently focused
  bool isElementFocused(int index) {
    if (_isDisposed) return false;
    return _currentFocusIndex == index;
  }

  /// Set focus to a specific element
  void setFocus(int index) {
    if (_isDisposed) return;
    _currentFocusIndex = index;
    _requestFocus();
  }

  /// Clear focus
  void clearFocus() {
    if (_isDisposed) return;
    _currentFocusIndex = -1;
    _isInTextField = false;
  }
}
