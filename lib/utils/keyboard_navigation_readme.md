# Keyboard Navigation Implementation Guide

This guide shows how to add keyboard navigation to all screens in the Family Manager app.

## Overview

The keyboard navigation system provides:
- **Enter**: Submit forms or activate focused buttons
- **Up/Down Arrows**: Navigate between form fields and buttons
- **Tab/Shift+Tab**: Navigate between elements
- **Escape**: Close dialogs or go back
- **Visual Focus**: Blue border around focused elements

## Quick Implementation

### 1. Import the Helper

```dart
import '../utils/keyboard_navigation_helper.dart';
```

### 2. Add Helper to Your State Class

```dart
class _YourScreenState extends State<YourScreen> {
  final _keyboardHelper = KeyboardNavigationHelper();
  
  @override
  void initState() {
    super.initState();
    // Count your TextFields and Buttons
    _keyboardHelper.initialize(
      buttonCount: 3,        // Number of main action buttons
      textFieldCount: 2,     // Number of input fields
    );
  }
  
  @override
  void dispose() {
    _keyboardHelper.dispose();
    super.dispose();
  }
}
```

### 3. Add Event Handlers

```dart
void _onButtonActivated(int buttonIndex) {
  switch (buttonIndex) {
    case 0: // First button
      _handleFirstAction();
      break;
    case 1: // Second button
      _handleSecondAction();
      break;
    // Add more cases as needed
  }
}

void _onTextFieldActivated(int textFieldIndex) {
  switch (textFieldIndex) {
    case 0: // First text field - move to next
      final nextFocus = _keyboardHelper.getTextFieldFocusNode(1);
      nextFocus?.requestFocus();
      break;
    case 1: // Last text field - submit form
      _handleSubmit();
      break;
  }
}

void _onEscape() {
  if (Navigator.canPop(context)) {
    Navigator.pop(context);
  }
}
```

### 4. Wrap Your Body with Keyboard Listener

```dart
@override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(title: Text('Your Screen')),
    body: _keyboardHelper.wrapWithKeyboardListener(
      onButtonActivated: _onButtonActivated,
      onTextFieldActivated: _onTextFieldActivated,
      onEscape: _onEscape,
      child: YourScreenContent(),
    ),
  );
}
```

### 5. Update TextFields to Use Focus Nodes

```dart
TextFormField(
  controller: _controller,
  focusNode: _keyboardHelper.getTextFieldFocusNode(0), // Index 0, 1, 2...
  decoration: InputDecoration(
    labelText: 'Your Label',
  ),
),
```

### 6. Update Buttons to Use Focus and Visual Feedback

```dart
_keyboardHelper.buildFocusedButton(
  index: 0, // Button index 0, 1, 2...
  child: ElevatedButton(
    onPressed: _yourButtonAction,
    child: Text('Your Button'),
  ),
),
```

## Screens to Update

Here's the list of screens that need keyboard navigation:

### ✅ Completed
- [x] `settings_screen.dart` (Already implemented)
- [x] `login_screen.dart` (Just completed)

### 🔄 To Be Implemented
- [ ] `dashboard_screen.dart`
- [ ] `family_list_screen.dart`
- [ ] `family_detail_screen.dart`
- [ ] `family_registration_screen.dart`
- [ ] `edit_family_screen.dart`
- [ ] `member_list_screen.dart`
- [ ] `member_profile_screen.dart`
- [ ] `member_detail_screen.dart`
- [ ] `edit_member_screen.dart`
- [ ] `events_screen.dart`
- [ ] `event_detail_screen.dart`
- [ ] `receipt_screen.dart`
- [ ] `bank_screen.dart`
- [ ] `voucher_screen.dart`
- [ ] `daily_report_screen.dart`
- [ ] `monthly_report_screen.dart`
- [ ] `yearly_report_screen.dart`
- [ ] `account_report_screen.dart`
- [ ] `combined_data_screen.dart`
- [ ] `database_info_screen.dart`
- [ ] `coming_soon_screen.dart`

## Tips for Each Screen Type

### Form Screens (Registration, Edit)
- Text fields first (0, 1, 2...)
- Buttons last (0, 1, 2...)
- Use Enter to submit, Escape to cancel

### List Screens (Family List, Member List)
- Count FloatingActionButton and major action buttons
- Add button indices for: Add, Search, Filter buttons

### Detail Screens (Family Detail, Member Detail)
- Count action buttons: Edit, Delete, etc.
- No text fields usually, just buttons

### Report Screens
- Count filter buttons, export buttons
- Date pickers can be treated as buttons

## Example Implementation for Dashboard

```dart
class _DashboardScreenState extends State<DashboardScreen> {
  final _keyboardHelper = KeyboardNavigationHelper();
  
  @override
  void initState() {
    super.initState();
    // Dashboard has: 6 main cards + settings button = 7 buttons
    _keyboardHelper.initialize(buttonCount: 7);
  }
  
  @override
  void dispose() {
    _keyboardHelper.dispose();
    super.dispose();
  }
  
  void _onButtonActivated(int buttonIndex) {
    switch (buttonIndex) {
      case 0: // Family Management
        Navigator.push(context, MaterialPageRoute(
          builder: (context) => FamilyListScreen()));
        break;
      case 1: // Member Profile
        Navigator.push(context, MaterialPageRoute(
          builder: (context) => MemberListScreen()));
        break;
      case 2: // Events
        Navigator.push(context, MaterialPageRoute(
          builder: (context) => EventsScreen()));
        break;
      // ... more cases
    }
  }
}
```

## Priority Order for Implementation

1. **High Priority** (User-facing forms):
   - `family_registration_screen.dart`
   - `edit_family_screen.dart`
   - `edit_member_screen.dart`

2. **Medium Priority** (Navigation screens):
   - `dashboard_screen.dart`
   - `family_list_screen.dart`
   - `member_list_screen.dart`

3. **Low Priority** (Report screens):
   - All report screens
   - `database_info_screen.dart`

## Testing

After implementing, test these key combinations:
- **Tab/Shift+Tab**: Navigate through all elements
- **Up/Down Arrows**: Navigate through elements
- **Enter**: Activate buttons and submit forms
- **Escape**: Go back or close dialogs

The focused element should have a blue border for visual feedback. 