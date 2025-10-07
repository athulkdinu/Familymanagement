import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/database_service.dart';
import '../providers/language_provider.dart';
import '../utils/keyboard_navigation_helper.dart';
import 'dart:developer' as developer;
import 'event_detail_screen.dart';
import 'package:flutter/foundation.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseService _databaseService = DatabaseService();
  final _keyboardHelper = KeyboardNavigationHelper();
  bool _isLoading = false;
  List<Event> _events = [];
  List<Event> _filteredEvents = [];
  final TextEditingController _searchController = TextEditingController();
  int _selectedIndex = 0;

  // Translations map made static const for better performance
  static const Map<String, Map<String, String>> _translations = {
    'en': {
      'events': 'Events',
      'refreshEvents': 'Refresh Events',
      'goToDashboard': 'Go to Dashboard',
      'loadingEvents': 'Loading events...',
      'createNewEvent': 'Create New Event',
      'eventName': 'Event Name',
      'enterEventName': 'Enter name of event',
      'pleaseEnterEventName': 'Please enter event name',
      'eventDate': 'Event Date',
      'change': 'Change',
      'costPerFamily': 'Cost Per Family',
      'enterCostPerFamily': 'Enter amount each family will be charged',
      'pleaseEnterCost': 'Please enter cost per family',
      'enterValidNumber': 'Please enter a valid number',
      'amountMustBeGreater': 'Amount must be greater than zero',
      'assignEventTo': 'Assign Event To',
      'allFamilies': 'All Families',
      'selectFamilies': 'Select Families',
      'searchFamilies': 'Search families...',
      'noFamiliesFound': 'No families found',
      'noFamiliesMatch': 'No families match the search criteria',
      'selectAll': 'Select All',
      'clearAll': 'Clear All',
      'selected': 'Selected',
      'of': 'of',
      'families': 'families',
      'createEvent': 'Create Event',
      'howEventsWork': 'How Events Work',
      'eventsWorkDescription':
          'When you create an event, it will be assigned to all registered families and the cost will be added to their debt. You can view and manage all events in the Event History tab.',
      'searchEvents': 'Search events...',
      'totalEvents': 'Total Events',
      'convertToDebt': 'Convert to Debt',
      'filtered': 'Filtered',
      'noEventsFound': 'No events found',
      'tryDifferentSearch': 'Try a different search term or clear the search',
      'createFirstEvent': 'Create your first event to get started',
      'clearSearch': 'Clear Search',
      'viewDetails': 'View Details',
      'createCommonReceiptEvent': 'Create Common Receipt Event',
      'addCommonReceiptEvent': 'Add Common Receipt Event',
      'selectEvent': 'Select Event',
      'customEventName': 'Custom Event Name',
      'enterCustomEventName': 'Enter name for the custom event',
      'pleaseSelectEvent': 'Please select an event',
      'pleaseEnterCustomName': 'Please enter a custom event name',
      'commonReceiptDescription':
          'This event will be available for selection in the common receipt section.',
      'cancel': 'Cancel',
      'create': 'Create',
      'eventCreatedSuccess': 'Event created successfully for',
      'errorCreatingEvent': 'Error creating event',
      'convertUnpaidEvents': 'Convert Unpaid Events to Debt',
      'selectAgeUnpaid': 'Select the age of unpaid events to convert:',
      'olderThan1Month': 'Older than 1 month',
      'olderThan2Months': 'Older than 2 months',
      'olderThan3Months': 'Older than 3 months',
      'olderThan6Months': 'Older than 6 months',
      'olderThan1Year': 'Older than 1 year',
      'olderThan2Years': 'Older than 2 years',
      'conversionWarning':
          'This will add unpaid event amounts to family debt and remove these events from payment screens.',
      'convert': 'Convert',
      'noEligibleEvents': 'No eligible unpaid events found older than',
      'months': 'months',
      'conversionComplete': 'Conversion Complete',
      'conversionSuccess': 'Successfully converted old unpaid events to debt:',
      'familiesUpdated': 'Families Updated:',
      'totalAmountAdded': 'Total Amount Added to Debt:',
      'debtAddedMessage':
          'These amounts have been added to the "Previous Debt" event for each family and can be paid through the member receipt page.',
      'ok': 'OK'
    },
    'ml': {
      'events': 'ഇവന്റുകൾ',
      'refreshEvents': 'ഇവന്റുകൾ പുതുക്കുക',
      'goToDashboard': 'ഡാഷ്ബോർഡിലേക്ക് പോകുക',
      'loadingEvents': 'ഇവന്റുകൾ ലോഡ് ചെയ്യുന്നു...',
      'createNewEvent': 'പുതിയ ഇവന്റ് സൃഷ്ടിക്കുക',
      'eventName': 'ഇവന്റിന്റെ പേര്',
      'enterEventName': 'ഇവന്റിന്റെ പേര് നൽകുക',
      'pleaseEnterEventName': 'ദയവായി ഇവന്റിന്റെ പേര് നൽകുക',
      'eventDate': 'ഇവന്റ് തീയതി',
      'change': 'മാറ്റുക',
      'costPerFamily': 'കുടുംബത്തിന് ചെലവ്',
      'enterCostPerFamily': 'ഓരോ കുടുംബത്തിനും ചാർജ് ചെയ്യേണ്ട തുക നൽകുക',
      'pleaseEnterCost': 'ദയവായി കുടുംബത്തിന് ചെലവ് നൽകുക',
      'enterValidNumber': 'ദയവായി സാധുവായ നമ്പർ നൽകുക',
      'amountMustBeGreater': 'തുക പൂജ്യത്തേക്കാൾ കൂടുതലായിരിക്കണം',
      'assignEventTo': 'ഇവന്റ് നൽകുക',
      'allFamilies': 'എല്ലാ കുടുംബങ്ങൾക്കും',
      'selectFamilies': 'കുടുംബങ്ങൾ തിരഞ്ഞെടുക്കുക',
      'searchFamilies': 'കുടുംബങ്ങൾ തിരയുക...',
      'noFamiliesFound': 'കുടുംബങ്ങൾ കണ്ടെത്തിയില്ല',
      'noFamiliesMatch':
          'തിരയൽ മാനദണ്ഡങ്ങളുമായി പൊരുത്തപ്പെടുന്ന കുടുംബങ്ങളില്ല',
      'selectAll': 'എല്ലാം തിരഞ്ഞെടുക്കുക',
      'clearAll': 'എല്ലാം മായ്ക്കുക',
      'selected': 'തിരഞ്ഞെടുത്തു',
      'of': 'ൽ നിന്ന്',
      'families': 'കുടുംബങ്ങൾ',
      'createEvent': 'ഇവന്റ് സൃഷ്ടിക്കുക',
      'howEventsWork': 'ഇവന്റുകൾ എങ്ങനെ പ്രവർത്തിക്കുന്നു',
      'eventsWorkDescription':
          'നിങ്ങൾ ഒരു ഇവന്റ് സൃഷ്ടിക്കുമ്പോൾ, അത് എല്ലാ രജിസ്റ്റർ ചെയ്ത കുടുംബങ്ങൾക്കും നൽകപ്പെടുകയും ചെലവ് അവരുടെ കുടിശ്ശികയിലേക്ക് ചേർക്കപ്പെടുകയും ചെയ്യും. ഇവന്റ് ഹിസ്റ്ററി ടാബിൽ നിങ്ങൾക്ക് എല്ലാ ഇവന്റുകളും കാണാനും മാനേജ് ചെയ്യാനും കഴിയും.',
      'searchEvents': 'ഇവന്റുകൾ തിരയുക...',
      'totalEvents': 'ആകെ ഇവന്റുകൾ',
      'convertToDebt': 'കുടിശ്ശികയിലേക്ക് മാറ്റുക',
      'filtered': 'ഫിൽട്ടർ ചെയ്തവ',
      'noEventsFound': 'ഇവന്റുകൾ കണ്ടെത്തിയില്ല',
      'tryDifferentSearch':
          'മറ്റൊരു തിരയൽ പദം ഉപയോഗിക്കുക അല്ലെങ്കിൽ തിരയൽ മായ്ക്കുക',
      'createFirstEvent': 'ആദ്യ ഇവന്റ് സൃഷ്ടിച്ച് തുടങ്ങുക',
      'clearSearch': 'തിരയൽ മായ്ക്കുക',
      'viewDetails': 'വിശദാംശങ്ങൾ കാണുക',
      'createCommonReceiptEvent': 'പൊതു രസീത് ഇവന്റ് സൃഷ്ടിക്കുക',
      'addCommonReceiptEvent': 'പൊതു രസീത് ഇവന്റ് ചേർക്കുക',
      'selectEvent': 'ഇവന്റ് തിരഞ്ഞെടുക്കുക',
      'customEventName': 'കസ്റ്റം ഇവന്റ് പേര്',
      'enterCustomEventName': 'കസ്റ്റം ഇവന്റിന്റെ പേര് നൽകുക',
      'pleaseSelectEvent': 'ദയവായി ഒരു ഇവന്റ് തിരഞ്ഞെടുക്കുക',
      'pleaseEnterCustomName': 'ദയവായി കസ്റ്റം ഇവന്റിന്റെ പേര് നൽകുക',
      'commonReceiptDescription':
          'ഈ ഇവന്റ് പൊതു രസീത് വിഭാഗത്തിൽ തിരഞ്ഞെടുക്കാൻ ലഭ്യമാകും.',
      'cancel': 'റദ്ദാക്കുക',
      'create': 'സൃഷ്ടിക്കുക',
      'eventCreatedSuccess': 'ഇവന്റ് വിജയകരമായി സൃഷ്ടിച്ചു',
      'errorCreatingEvent': 'ഇവന്റ് സൃഷ്ടിക്കുന്നതിൽ പിശക്',
      'convertUnpaidEvents': 'അടയ്ക്കാത്ത ഇവന്റുകൾ കുടിശ്ശികയിലേക്ക് മാറ്റുക',
      'selectAgeUnpaid':
          'മാറ്റേണ്ട പഴയ അടയ്ക്കാത്ത ഇവന്റുകളുടെ കാലപ്പഴക്കം തിരഞ്ഞെടുക്കുക:',
      'olderThan1Month': '1 മാസത്തിൽ കൂടുതൽ പഴയത്',
      'olderThan2Months': '2 മാസത്തിൽ കൂടുതൽ പഴയത്',
      'olderThan3Months': '3 മാസത്തിൽ കൂടുതൽ പഴയത്',
      'olderThan6Months': '6 മാസത്തിൽ കൂടുതൽ പഴയത്',
      'olderThan1Year': '1 വർഷത്തിൽ കൂടുതൽ പഴയത്',
      'olderThan2Years': '2 വർഷത്തിൽ കൂടുതൽ പഴയത്',
      'conversionWarning':
          'ഇത് അടയ്ക്കാത്ത ഇവന്റുകളുടെ തുക കുടുംബ കുടിശ്ശികയിലേക്ക് ചേർക്കുകയും പേയ്മെന്റ് സ്ക്രീനുകളിൽ നിന്ന് ഈ ഇവന്റുകൾ നീക്കം ചെയ്യുകയും ചെയ്യും.',
      'convert': 'മാറ്റുക',
      'noEligibleEvents': 'യോഗ്യമായ അടയ്ക്കാത്ത ഇവന്റുകൾ കണ്ടെത്തിയില്ല',
      'months': 'മാസങ്ങൾ',
      'conversionComplete': 'മാറ്റം പൂർത്തിയായി',
      'conversionSuccess':
          'പഴയ അടയ്ക്കാത്ത ഇവന്റുകൾ വിജയകരമായി കുടിശ്ശികയിലേക്ക് മാറ്റി:',
      'familiesUpdated': 'അപ്ഡേറ്റ് ചെയ്ത കുടുംബങ്ങൾ:',
      'totalAmountAdded': 'കുടിശ്ശികയിലേക്ക് ചേർത്ത ആകെ തുക:',
      'debtAddedMessage':
          'ഈ തുകകൾ ഓരോ കുടുംബത്തിന്റെയും "മുൻ കുടിശ്ശിക" ഇവന്റിലേക്ക് ചേർത്തിട്ടുണ്ട്, അംഗ രസീത് പേജിലൂടെ അടയ്ക്കാവുന്നതാണ്.',
      'ok': 'ശരി'
    }
  };

  // Helper function to get translations
  String _translate(String key) {
    return _translations[
            Provider.of<LanguageProvider>(context, listen: false).isEnglish
                ? 'en'
                : 'ml']?[key] ??
        key;
  }

  // Form controllers
  final TextEditingController _eventNameController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  final TextEditingController _costPerFamilyController =
      TextEditingController();

  // For member selection
  bool _assignToAllFamilies = true;
  List<Family> _allFamilies = [];
  List<Family> _filteredFamilies = [];
  Set<String> _selectedFamilyIds = {};
  final TextEditingController _familySearchController = TextEditingController();

  @override
  void initState() {
    super.initState();

    // Initialize keyboard navigation:
    // 6 buttons total: 1 common receipt, 1 create event, 1 date picker, 2 tab buttons, 1 convert to debt
    // 3 text fields: event name, cost per family, family search
    _keyboardHelper.initialize(buttonCount: 6, textFieldCount: 3);

    _loadEvents();
  }

  @override
  void dispose() {
    _keyboardHelper.dispose();
    _eventNameController.dispose();
    _costPerFamilyController.dispose();
    _searchController.dispose();
    _familySearchController.dispose();
    super.dispose();
  }

  void _onNavItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
      if (index == 1) {
        // If switching to Event History, make sure events are loaded
        _loadEvents();
      }
    });
  }

  void _onButtonActivated(int buttonIndex) {
    switch (buttonIndex) {
      case 0: // Common Receipt Event button
        _showCommonReceiptEventDialog(context);
        break;
      case 1: // Create Event button
        if (!_isLoading) _createEvent();
        break;
      case 2: // Date picker button
        _selectDate();
        break;
      case 3: // Create Event tab
        setState(() => _selectedIndex = 0);
        break;
      case 4: // Event History tab
        setState(() => _selectedIndex = 1);
        break;
      case 5: // Convert to Debt button (if visible)
        _showConvertToDebtDialog();
        break;
    }
  }

  void _onTextFieldActivated(int index) {
    switch (index) {
      case 0: // Event name field
        if (!_isLoading) _createEvent();
        break;
      case 1: // Cost per family field
        if (!_isLoading) _createEvent();
        break;
      case 2: // Family search field
        // No specific action for search activation
        break;
    }
  }

  void _onEscape() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _loadEvents() async {
    setState(() => _isLoading = true);
    try {
      final events = await _databaseService.getAllEvents();
      final allFamilies = await _databaseService.getAllFamilies();

      // Filter out blocked families - only include active (non-blocked) families
      final activeFamilies =
          allFamilies.where((family) => !family.blocked).toList();

      setState(() {
        _events = events;
        _filteredEvents = events;
        _allFamilies = activeFamilies;
        _filteredFamilies = List.from(activeFamilies);
        _isLoading = false;
      });
    } catch (e) {
      if (kDebugMode) {
        developer.log('Error loading events: $e', name: 'EventsScreen');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading events: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  void _filterEvents(String query) {
    if (query.isEmpty) {
      setState(() {
        _filteredEvents = List.from(_events);
      });
    } else {
      final lowercaseQuery = query.toLowerCase();
      setState(() {
        _filteredEvents = _events
            .where((event) =>
                event.eventName.toLowerCase().contains(lowercaseQuery))
            .toList();
      });
    }
    // Filter applied: "$query" - Found ${_filteredEvents.length} events out of ${_events.length}
  }

  void _filterFamilyList(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredFamilies = List.from(_allFamilies);
      } else {
        final lowercaseQuery = query.toLowerCase();
        _filteredFamilies = _allFamilies.where((family) {
          final headName = family.headName.toLowerCase();
          final familyId = family.familyId.toLowerCase();
          return headName.contains(lowercaseQuery) ||
              familyId.contains(lowercaseQuery);
        }).toList();
      }
    });
  }

  Future<void> _createEvent() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Get families to assign to event
      final List<Family> targetFamilies = _assignToAllFamilies
          ? _allFamilies
          : _allFamilies
              .where((f) => _selectedFamilyIds.contains(f.familyId))
              .toList();

      final numFamilies = targetFamilies.length;

      if (numFamilies == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'No families selected. Please select at least one family for the event.'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isLoading = false);
        return;
      }

      // Get cost per family directly from input
      final costPerFamily = double.parse(_costPerFamilyController.text);

      // Create event
      final event = Event(
        eventName: _eventNameController.text,
        eventDate: _selectedDate,
        costPerFamily: costPerFamily,
      );

      developer.log(
          'Creating event: ${event.eventName} with cost per family: $costPerFamily for $numFamilies families',
          name: 'EventsScreen');

      // Insert event and get the ID
      final eventId = await _databaseService.insertEvent(event);

      // Create event assignments for selected families and update debt
      final db = await _databaseService.database;
      await db.transaction((txn) async {
        for (var family in targetFamilies) {
          // Create assignment
          await txn.insert('event_assignment', {
            'family_id': family.familyId,
            'event_id': eventId,
            'event_name': event.eventName,
            'is_paid': 0,
            'remaining': costPerFamily,
          });
          // Update family debt
          await txn.rawUpdate(
            'UPDATE family SET debt = debt + ? WHERE family_id = ?',
            [costPerFamily, family.familyId],
          );
        }
      });

      developer.log(
          'Created $numFamilies event assignments for event ${event.eventName}',
          name: 'EventsScreen');

      // Reset form
      _resetForm();

      // Refresh events list
      await _loadEvents();

      // Switch to event history tab
      setState(() {
        _selectedIndex = 1;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Event "${event.eventName}" created successfully for $numFamilies families'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e, stackTrace) {
      developer.log('Error creating event',
          name: 'EventsScreen', error: e, stackTrace: stackTrace);
      if (kDebugMode) {
        developer.log('ERROR: Failed to create event: $e',
            name: 'EventsScreen');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _eventNameController.clear();
    _selectedDate = DateTime.now();
    _costPerFamilyController.clear();
    _familySearchController.clear();
    setState(() {
      _assignToAllFamilies = true;
      _selectedFamilyIds.clear();
      _filteredFamilies = List.from(_allFamilies);
    });
  }

  // Method to show dialog for creating common receipt events
  void _showCommonReceiptEventDialog(BuildContext context) {
    final TextEditingController eventNameController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(
          'Add Common Receipt Event',
          style: TextStyle(
            color: Colors.green.shade700,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: eventNameController,
                decoration: InputDecoration(
                  labelText: _translate('eventName'),
                  hintText: _translate('enterEventName'),
                  prefixIcon: Icon(Icons.event, color: Colors.green.shade600),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        BorderSide(color: Colors.green.shade600, width: 2),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return _translate('pleaseEnterEventName');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              Text(
                _translate('commonReceiptDescription'),
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              _translate('cancel'),
              style: TextStyle(color: Colors.grey.shade700),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                try {
                  setState(() => _isLoading = true);
                  Navigator.of(context).pop(); // Close dialog

                  // Create a special common receipt event
                  final event = Event(
                    eventName: eventNameController.text,
                    eventDate: DateTime.now(),
                    costPerFamily:
                        0, // No cost per family for common receipt events
                    isCommonReceiptEvent: true, // Mark as common receipt event
                  );

                  // Insert the event
                  await _databaseService.insertEvent(event);

                  // Show success message
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                            'Common receipt event "${eventNameController.text}" created successfully'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }

                  // Refresh events list
                  await _loadEvents();
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error: ${e.toString()}'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                } finally {
                  if (mounted) {
                    setState(() => _isLoading = false);
                  }
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade600,
              foregroundColor: Colors.white,
            ),
            child: Text(_translate('create')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Colors.indigo.shade700;
    final secondaryColor = Colors.deepPurple.shade600;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _translate('events'),
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: _translate('refreshEvents'),
              onPressed: _loadEvents,
            ),
            IconButton(
              icon: Text(
                context.watch<LanguageProvider>().isEnglish ? 'ML' : 'EN',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              onPressed: () {
                context.read<LanguageProvider>().toggleLanguage();
              },
              tooltip: context.watch<LanguageProvider>().isEnglish
                  ? 'Switch to Malayalam'
                  : 'Switch to English',
            ),
            IconButton(
              icon: const Icon(Icons.home),
              tooltip: _translate('goToDashboard'),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        body: _keyboardHelper.wrapWithKeyboardListener(
          onButtonActivated: _onButtonActivated,
          onTextFieldActivated: _onTextFieldActivated,
          onEscape: _onEscape,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [primaryColor.withValues(alpha: 0.05), Colors.white],
                stops: const [0.0, 0.4],
              ),
            ),
            child: _isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(
                          color: primaryColor,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _translate('loadingEvents'),
                          style: GoogleFonts.poppins(
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  )
                : _selectedIndex == 0
                    ? _buildCreateEventTab(primaryColor, secondaryColor)
                    : _buildEventsListTab(primaryColor, secondaryColor),
          ),
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) {
            _onNavItemTapped(index);
            // Update keyboard helper button focus indices for tabs
            if (index == 0) {
              _keyboardHelper.setFocus(3); // Create Event tab button index
            } else {
              _keyboardHelper.setFocus(4); // Event History tab button index
            }
          },
          selectedItemColor: primaryColor,
          selectedLabelStyle: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: GoogleFonts.poppins(),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.add_circle_outline),
              label: 'Create Event',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.event_note),
              label: 'Event History',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreateEventTab(Color primaryColor, Color secondaryColor) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Common Receipt Event Button
          Card(
            elevation: 3,
            margin: const EdgeInsets.only(bottom: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Colors.green.shade300, width: 1),
            ),
            child: _keyboardHelper.buildFocusedButton(
              index: 0,
              child: InkWell(
                onTap: () => _showCommonReceiptEventDialog(context),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.receipt_long,
                          color: Colors.green.shade700,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _translate('createCommonReceiptEvent'),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade700,
                              ),
                            ),
                            Text(
                              _translate('addCommonReceiptEvent'),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios,
                        color: Colors.green.shade700,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          Card(
            elevation: 4,
            shadowColor: Colors.black.withValues(alpha: 0.1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Section header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.event_available_rounded,
                            color: primaryColor,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _translate('createNewEvent'),
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: primaryColor,
                                ),
                              ),
                              Text(
                                'This will add the event for all registered families',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Event name
                    Focus(
                      focusNode: _keyboardHelper.getTextFieldFocusNode(0),
                      child: Builder(
                        builder: (context) {
                          final isFocused = Focus.of(context).hasFocus;
                          return Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: isFocused
                                  ? Border.all(
                                      color: Colors.blue.shade500, width: 2)
                                  : null,
                            ),
                            child: TextFormField(
                              controller: _eventNameController,
                              decoration: InputDecoration(
                                labelText: _translate('eventName'),
                                hintText: _translate('enterEventName'),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                prefixIcon: Icon(
                                  Icons.celebration_rounded,
                                  color: primaryColor.withValues(alpha: 0.7),
                                ),
                                floatingLabelStyle:
                                    TextStyle(color: primaryColor),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide:
                                      BorderSide(color: primaryColor, width: 2),
                                ),
                              ),
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return _translate('pleaseEnterEventName');
                                }
                                return null;
                              },
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Event date
                    _keyboardHelper.buildFocusedButton(
                      index: 2,
                      child: InkWell(
                        onTap: () async {
                          final DateTime? picked = await showDatePicker(
                            context: context,
                            initialDate: _selectedDate,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                            builder: (BuildContext context, Widget? child) {
                              return Theme(
                                data: ThemeData.light().copyWith(
                                  colorScheme: ColorScheme.light(
                                    primary: primaryColor,
                                  ),
                                  buttonTheme: const ButtonThemeData(
                                    textTheme: ButtonTextTheme.primary,
                                  ),
                                ),
                                child: child!,
                              );
                            },
                          );
                          if (picked != null && picked != _selectedDate) {
                            setState(() {
                              _selectedDate = picked;
                            });
                          }
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 14,
                            horizontal: 16,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade400),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_today_rounded,
                                color: primaryColor.withValues(alpha: 0.7),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _translate('eventDate'),
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  Text(
                                    DateFormat('dd MMM, yyyy')
                                        .format(_selectedDate),
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.grey.shade800,
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              Text(
                                _translate('change'),
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: primaryColor,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Cost per family
                    Focus(
                      focusNode: _keyboardHelper.getTextFieldFocusNode(1),
                      child: Builder(
                        builder: (context) {
                          final isFocused = Focus.of(context).hasFocus;
                          return Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: isFocused
                                  ? Border.all(
                                      color: Colors.blue.shade500, width: 2)
                                  : null,
                            ),
                            child: TextFormField(
                              controller: _costPerFamilyController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: _translate('costPerFamily'),
                                hintText: _translate('enterCostPerFamily'),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                prefixIcon: Icon(
                                  Icons.currency_rupee_rounded,
                                  color: primaryColor.withValues(alpha: 0.7),
                                ),
                                floatingLabelStyle:
                                    TextStyle(color: primaryColor),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide:
                                      BorderSide(color: primaryColor, width: 2),
                                ),
                              ),
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return _translate('pleaseEnterCost');
                                }
                                if (double.tryParse(value) == null) {
                                  return _translate('enterValidNumber');
                                }
                                if (double.parse(value) <= 0) {
                                  return _translate('amountMustBeGreater');
                                }
                                return null;
                              },
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 25),

                    // Family Assignment Section
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _translate('assignEventTo'),
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Toggle between all families and selected families
                        Row(
                          children: [
                            Expanded(
                              child: RadioListTile<bool>(
                                title: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _translate('allFamilies'),
                                      style: GoogleFonts.poppins(fontSize: 14),
                                    ),
                                    Text(
                                      context
                                              .watch<LanguageProvider>()
                                              .isEnglish
                                          ? '(Excludes blocked families)'
                                          : '(ബ്ലോക്ക് ചെയ്ത കുടുംബങ്ങൾ ഒഴികെ)',
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        color: Colors.grey.shade600,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ],
                                ),
                                value: true,
                                groupValue: _assignToAllFamilies,
                                activeColor: primaryColor,
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                onChanged: (value) {
                                  setState(() {
                                    _assignToAllFamilies = value!;
                                  });
                                },
                              ),
                            ),
                            Expanded(
                              child: RadioListTile<bool>(
                                title: Text(
                                  _translate('selectFamilies'),
                                  style: GoogleFonts.poppins(fontSize: 14),
                                ),
                                value: false,
                                groupValue: _assignToAllFamilies,
                                activeColor: primaryColor,
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                onChanged: (value) {
                                  setState(() {
                                    _assignToAllFamilies = value!;
                                  });
                                },
                              ),
                            ),
                          ],
                        ),

                        // Show family selection when "Select Families" is chosen
                        if (!_assignToAllFamilies) ...[
                          const SizedBox(height: 10),

                          // Search field for families
                          Focus(
                            focusNode: _keyboardHelper.getTextFieldFocusNode(2),
                            child: Builder(
                              builder: (context) {
                                final isFocused = Focus.of(context).hasFocus;
                                return Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    border: isFocused
                                        ? Border.all(
                                            color: Colors.blue.shade500,
                                            width: 2)
                                        : null,
                                  ),
                                  child: TextField(
                                    controller: _familySearchController,
                                    decoration: InputDecoration(
                                      hintText: _translate('searchFamilies'),
                                      prefixIcon: Icon(Icons.search,
                                          color: Colors.grey.shade600),
                                      suffixIcon: _familySearchController
                                              .text.isNotEmpty
                                          ? IconButton(
                                              icon: Icon(Icons.clear,
                                                  color: Colors.grey.shade600),
                                              onPressed: () {
                                                _familySearchController.clear();
                                                _filterFamilyList('');
                                              },
                                            )
                                          : null,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: BorderSide(
                                            color: Colors.grey.shade300),
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        vertical: 12,
                                        horizontal: 16,
                                      ),
                                    ),
                                    onChanged: _filterFamilyList,
                                  ),
                                );
                              },
                            ),
                          ),

                          const SizedBox(height: 10),
                          Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            height: 200,
                            child: _filteredFamilies.isEmpty
                                ? Center(
                                    child: Text(
                                      _familySearchController.text.isEmpty
                                          ? _translate('noFamiliesFound')
                                          : _translate('noFamiliesMatch'),
                                      style: TextStyle(
                                          color: Colors.grey.shade600),
                                    ),
                                  )
                                : ListView.builder(
                                    itemCount: _filteredFamilies.length,
                                    itemBuilder: (context, index) {
                                      final family = _filteredFamilies[index];
                                      return CheckboxListTile(
                                        title: Text(
                                          '${family.familyId} - ${family.headName}',
                                          style:
                                              GoogleFonts.poppins(fontSize: 14),
                                        ),
                                        value: _selectedFamilyIds
                                            .contains(family.familyId),
                                        onChanged: (bool? value) {
                                          setState(() {
                                            if (value == true) {
                                              _selectedFamilyIds
                                                  .add(family.familyId);
                                            } else {
                                              _selectedFamilyIds
                                                  .remove(family.familyId);
                                            }
                                          });
                                        },
                                        activeColor: primaryColor,
                                        dense: true,
                                        controlAffinity:
                                            ListTileControlAffinity.leading,
                                      );
                                    },
                                  ),
                          ),
                          if (_allFamilies.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  icon: Icon(Icons.select_all,
                                      size: 18, color: primaryColor),
                                  label: Text(_translate('selectAll'),
                                      style: TextStyle(color: primaryColor)),
                                  onPressed: () {
                                    setState(() {
                                      _selectedFamilyIds = _allFamilies
                                          .map((family) => family.familyId)
                                          .toSet();
                                    });
                                  },
                                ),
                                TextButton.icon(
                                  icon: Icon(Icons.deselect,
                                      size: 18, color: Colors.red.shade700),
                                  label: Text(_translate('clearAll'),
                                      style: TextStyle(
                                          color: Colors.red.shade700)),
                                  onPressed: () {
                                    setState(() {
                                      _selectedFamilyIds.clear();
                                    });
                                  },
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_translate('selected')} ${_selectedFamilyIds.length} ${_translate('of')} ${_allFamilies.length} ${_translate('families')}',
                                style: TextStyle(
                                  fontStyle: FontStyle.italic,
                                  color: Colors.grey.shade700,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                context.watch<LanguageProvider>().isEnglish
                                    ? '* Blocked families are not shown'
                                    : '* ബ്ലോക്ക് ചെയ്ത കുടുംബങ്ങൾ കാണിച്ചിട്ടില്ല',
                                style: TextStyle(
                                  fontStyle: FontStyle.italic,
                                  color: Colors.orange.shade600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Submit button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: _keyboardHelper.buildFocusedButton(
                        index: 1,
                        child: ElevatedButton.icon(
                          onPressed: _isLoading ? null : _createEvent,
                          icon: const Icon(Icons.add_circle_outline),
                          label: Text(
                            _translate('createEvent'),
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            elevation: 2,
                            shadowColor: primaryColor.withValues(alpha: 0.3),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Information Card
          Card(
            elevation: 2,
            shadowColor: Colors.black.withValues(alpha: 0.1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            color: secondaryColor.withValues(alpha: 0.05),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: secondaryColor.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.info_outline_rounded,
                      color: secondaryColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _translate('howEventsWork'),
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: secondaryColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _translate('eventsWorkDescription'),
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventsListTab(Color primaryColor, Color secondaryColor) {
    // Separate events into member events and common events
    final memberEvents = _filteredEvents
        .where((event) => event.isCommonReceiptEvent != true)
        .toList();
    final commonEvents = _filteredEvents
        .where((event) => event.isCommonReceiptEvent == true)
        .toList();

    return Column(
      children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 0.0),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              onChanged: _filterEvents,
              decoration: InputDecoration(
                hintText: _translate('searchEvents'),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: primaryColor.withValues(alpha: 0.7),
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.clear_rounded,
                          color: Colors.grey.shade600,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          _filterEvents('');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 16.0,
                  horizontal: 20.0,
                ),
              ),
              style: GoogleFonts.poppins(
                fontSize: 15,
                color: Colors.grey.shade800,
              ),
            ),
          ),
        ),

        // Events count and controls
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: secondaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.event_note_rounded,
                        color: secondaryColor,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _translate('totalEvents'),
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        Text(
                          '${_events.length}',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade900,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                _keyboardHelper.buildFocusedButton(
                  index: 5,
                  child: ElevatedButton.icon(
                    onPressed: _showConvertToDebtDialog,
                    icon: Icon(
                      Icons.swap_horiz_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    label: Text(
                      _translate('convertToDebt'),
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 48, 63, 159),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.filter_list_rounded,
                        color: primaryColor,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _translate('filtered'),
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        Text(
                          '${_filteredEvents.length}',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade900,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Events Tables - Split into two columns
        Expanded(
          child: _filteredEvents.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.event_busy_rounded,
                        size: 64,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _translate('noEventsFound'),
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _searchController.text.isNotEmpty
                            ? _translate('tryDifferentSearch')
                            : _translate('createFirstEvent'),
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (_searchController.text.isNotEmpty)
                        ElevatedButton.icon(
                          onPressed: () {
                            _searchController.clear();
                            _filterEvents('');
                          },
                          icon: const Icon(Icons.clear),
                          label: Text(_translate('clearSearch')),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        )
                      else
                        ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              _selectedIndex = 0;
                            });
                          },
                          icon: const Icon(Icons.add_circle_outline),
                          label: Text(_translate('createEvent')),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadEvents,
                  color: primaryColor,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Row(
                      children: [
                        // Member Events Table (Left Side)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Member Events Header
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: primaryColor.withValues(alpha: 0.1),
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(12),
                                    topRight: Radius.circular(12),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.groups_rounded,
                                      color: primaryColor,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Member Events (${memberEvents.length})',
                                      style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: primaryColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Member Events List
                              Expanded(
                                child: _buildEventsList(
                                    memberEvents, primaryColor, secondaryColor),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 8),

                        // Common Events Table (Right Side)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Common Events Header
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade100
                                      .withValues(alpha: 0.8),
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(12),
                                    topRight: Radius.circular(12),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.receipt_long_rounded,
                                      color: Colors.green.shade700,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Common Events (${commonEvents.length})',
                                      style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.green.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Common Events List
                              Expanded(
                                child: _buildEventsList(
                                    commonEvents,
                                    Colors.green.shade700,
                                    Colors.green.shade600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  // Helper method to build events list for both member and common events
  Widget _buildEventsList(
      List<Event> events, Color primaryColor, Color secondaryColor) {
    if (events.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(12),
            bottomRight: Radius.circular(12),
          ),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.event_busy_rounded,
                  size: 48,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 12),
                Text(
                  'No events found',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: events.length,
        itemBuilder: (context, index) {
          final event = events[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              elevation: 2,
              shadowColor: Colors.black.withValues(alpha: 0.08),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => EventDetailScreen(
                        eventId: event.eventId!,
                      ),
                    ),
                  ).then((_) => _loadEvents());
                },
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: secondaryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              event.isCommonReceiptEvent == true
                                  ? Icons.receipt_long_rounded
                                  : Icons.event_rounded,
                              color: secondaryColor,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  event.eventName,
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.shade800,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today_rounded,
                                      size: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      DateFormat('dd MMM, yyyy')
                                          .format(event.eventDate),
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (event.costPerFamily > 0) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            NumberFormat.currency(
                              symbol: '₹',
                              decimalDigits: 0,
                            ).format(event.costPerFamily),
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: primaryColor,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: event.converted == 1
                                  ? Colors.orange.shade100
                                  : Colors.green.shade100,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  event.converted == 1
                                      ? Icons.swap_horiz
                                      : Icons.check_circle,
                                  size: 12,
                                  color: event.converted == 1
                                      ? Colors.orange.shade700
                                      : Colors.green.shade700,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  event.converted == 1 ? 'Converted' : 'Active',
                                  style: GoogleFonts.poppins(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                    color: event.converted == 1
                                        ? Colors.orange.shade700
                                        : Colors.green.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 12,
                            color: secondaryColor,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // Add this method to show the dialog for converting unpaid events to debt
  void _showConvertToDebtDialog() {
    // Default selected period is 3 months
    int selectedMonths = 3;

    showDialog(
      context: context,
      builder: (BuildContext context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(
                  Icons.swap_horiz_rounded,
                  color: Colors.orange.shade700,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _translate('convertUnpaidEvents'),
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: Colors.orange.shade700,
                    ),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _translate('selectAgeUnpaid'),
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      _buildTimePeriodRadio(
                          1, _translate('olderThan1Month'), selectedMonths,
                          (value) {
                        setState(() => selectedMonths = value);
                      }),
                      _buildTimePeriodRadio(
                          2, _translate('olderThan2Months'), selectedMonths,
                          (value) {
                        setState(() => selectedMonths = value);
                      }),
                      _buildTimePeriodRadio(
                          3, _translate('olderThan3Months'), selectedMonths,
                          (value) {
                        setState(() => selectedMonths = value);
                      }),
                      _buildTimePeriodRadio(
                          6, _translate('olderThan6Months'), selectedMonths,
                          (value) {
                        setState(() => selectedMonths = value);
                      }),
                      _buildTimePeriodRadio(
                          12, _translate('olderThan1Year'), selectedMonths,
                          (value) {
                        setState(() => selectedMonths = value);
                      }),
                      _buildTimePeriodRadio(
                          24, _translate('olderThan2Years'), selectedMonths,
                          (value) {
                        setState(() => selectedMonths = value);
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.amber.shade800,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _translate('conversionWarning'),
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Colors.amber.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  _translate('cancel'),
                  style: GoogleFonts.poppins(
                    color: Colors.grey.shade700,
                  ),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange.shade700,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  _showEligibleEventsForConversion(selectedMonths);
                },
                child: Text(
                  _translate('convert'),
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // Helper widget for radio buttons in the dialog
  Widget _buildTimePeriodRadio(
      int months, String label, int selectedMonths, Function(int) onChanged) {
    return RadioListTile<int>(
      title: Text(
        label,
        style: GoogleFonts.poppins(fontSize: 14),
      ),
      value: months,
      groupValue: selectedMonths,
      activeColor: Colors.orange.shade700,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      dense: true,
      onChanged: (value) {
        if (value != null) {
          onChanged(value);
        }
      },
    );
  }

  // Method to show eligible events for conversion
  Future<void> _showEligibleEventsForConversion(int months) async {
    setState(() => _isLoading = true);

    try {
      // Calculate the cutoff date based on selected months
      final cutoffDate = DateTime.now().subtract(Duration(days: months * 30));

      final db = await _databaseService.database;

      // Find all unpaid events that are older than the cutoff date, grouped by event
      final eventsQuery = '''
        SELECT 
          e.event_id,
          e.event_name,
          e.event_date,
          e.cost_per_family,
          COUNT(DISTINCT ea.family_id) as family_count,
          SUM(ea.remaining) as total_remaining
        FROM 
          event_assignment ea
        JOIN 
          events e ON ea.event_id = e.event_id
        WHERE 
          ea.is_paid = 0 
          AND e.event_date < ? 
          AND e.event_id != 0
          AND ea.is_converted = 0
          AND e.event_name != 'Previous Debt'
          AND ea.remaining > 0
        GROUP BY 
          e.event_id, e.event_name, e.event_date, e.cost_per_family
        ORDER BY 
          e.event_date DESC
      ''';

      final List<Map<String, dynamic>> eligibleEvents =
          await db.rawQuery(eventsQuery, [cutoffDate.toIso8601String()]);

      setState(() => _isLoading = false);

      if (eligibleEvents.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  '${_translate('noEligibleEvents')} $months ${_translate('months')}'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      // Show dialog with selectable events
      _showEventSelectionDialog(eligibleEvents, months);
    } catch (e) {
      if (kDebugMode) {
        developer.log('Error fetching eligible events: $e',
            name: 'EventsScreen');
      }

      setState(() => _isLoading = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Method to show event selection dialog
  void _showEventSelectionDialog(
      List<Map<String, dynamic>> eligibleEvents, int months) {
    // Track selected events by event_id
    Set<int> selectedEventIds = {};

    // Initially select all events
    for (var event in eligibleEvents) {
      selectedEventIds.add(event['event_id'] as int);
    }

    showDialog(
      context: context,
      builder: (BuildContext context) => StatefulBuilder(
        builder: (context, setDialogState) {
          // Calculate totals for selected events
          double totalSelectedAmount = 0;
          int selectedCount = 0;
          int totalFamiliesAffected = 0;

          for (var event in eligibleEvents) {
            int eventId = event['event_id'] as int;
            if (selectedEventIds.contains(eventId)) {
              totalSelectedAmount += event['total_remaining'] as double;
              selectedCount++;
              totalFamiliesAffected += event['family_count'] as int;
            }
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(
                  Icons.list_alt_rounded,
                  color: Colors.orange.shade700,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Select Events to Convert',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: Colors.orange.shade700,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              height: 400,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Summary header
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Events older than $months ${_translate('months')}:',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Selected: $selectedCount/${eligibleEvents.length}',
                              style: GoogleFonts.poppins(fontSize: 12),
                            ),
                            Text(
                              'Amount: ${NumberFormat.currency(symbol: '₹', decimalDigits: 0).format(totalSelectedAmount)}',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.orange.shade700,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TextButton(
                              onPressed: () {
                                setDialogState(() {
                                  selectedEventIds.clear();
                                  for (var event in eligibleEvents) {
                                    selectedEventIds
                                        .add(event['event_id'] as int);
                                  }
                                });
                              },
                              child: Text('Select All',
                                  style: TextStyle(fontSize: 12)),
                            ),
                            TextButton(
                              onPressed: () {
                                setDialogState(() {
                                  selectedEventIds.clear();
                                });
                              },
                              child: Text('Clear All',
                                  style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Events list
                  Expanded(
                    child: ListView.builder(
                      itemCount: eligibleEvents.length,
                      itemBuilder: (context, index) {
                        final event = eligibleEvents[index];
                        int eventId = event['event_id'] as int;
                        bool isSelected = selectedEventIds.contains(eventId);

                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: CheckboxListTile(
                            value: isSelected,
                            onChanged: (bool? value) {
                              setDialogState(() {
                                if (value == true) {
                                  selectedEventIds.add(eventId);
                                } else {
                                  selectedEventIds.remove(eventId);
                                }
                              });
                            },
                            title: Text(
                              event['event_name'],
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Date: ${DateFormat('dd MMM, yyyy').format(DateTime.parse(event['event_date']))}',
                                  style: GoogleFonts.poppins(fontSize: 12),
                                ),
                                Text(
                                  'Families: ${event['family_count']}',
                                  style: GoogleFonts.poppins(fontSize: 12),
                                ),
                                Text(
                                  'Total Amount: ${NumberFormat.currency(symbol: '₹', decimalDigits: 0).format(event['total_remaining'])}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.red.shade600,
                                  ),
                                ),
                              ],
                            ),
                            activeColor: Colors.orange.shade700,
                            dense: true,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  _translate('cancel'),
                  style: GoogleFonts.poppins(
                    color: Colors.grey.shade700,
                  ),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      selectedCount > 0 ? Colors.orange.shade700 : Colors.grey,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: selectedCount > 0
                    ? () {
                        Navigator.pop(context);
                        _convertSelectedEventsToDebt(
                            eligibleEvents, selectedEventIds, months);
                      }
                    : null,
                child: Text(
                  'Convert Selected ($selectedCount)',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // Method to convert selected events to debt
  Future<void> _convertSelectedEventsToDebt(
      List<Map<String, dynamic>> allEvents,
      Set<int> selectedEventIds,
      int months) async {
    setState(() => _isLoading = true);

    try {
      final db = await _databaseService.database;

      // Filter only selected events
      final selectedEvents = allEvents.where((event) {
        int eventId = event['event_id'] as int;
        return selectedEventIds.contains(eventId);
      }).toList();

      if (selectedEvents.isEmpty) {
        setState(() => _isLoading = false);
        return;
      }

      // Begin a transaction for atomicity
      await db.transaction((txn) async {
        int familiesUpdated = 0;
        double totalDebtMoved = 0;

        // Process each selected event
        for (final event in selectedEvents) {
          final int eventId = event['event_id'] as int;
          final double totalEventAmount = event['total_remaining'] as double;

          // Get all unpaid assignments for this event
          final eventAssignments = await txn.query(
            'event_assignment',
            where: 'event_id = ? AND is_paid = 0 AND is_converted = 0',
            whereArgs: [eventId],
          );

          // Group assignments by family to calculate debt per family
          Map<String, double> familyDebtMap = {};

          for (final assignment in eventAssignments) {
            final String familyId = assignment['family_id'] as String;
            final double remaining = assignment['remaining'] as double;
            familyDebtMap[familyId] =
                (familyDebtMap[familyId] ?? 0) + remaining;
          }

          // Process each family for this event
          for (final familyEntry in familyDebtMap.entries) {
            final String familyId = familyEntry.key;
            final double debtAmount = familyEntry.value;

            if (debtAmount <= 0) continue;

            // Check if "Previous Debt" event_assignment exists for this family
            final prevDebtAssignment = await txn.query(
              'event_assignment',
              where: 'family_id = ? AND event_id = 0',
              whereArgs: [familyId],
            );

            if (prevDebtAssignment.isEmpty) {
              // Create a new "Previous Debt" assignment for this family
              await txn.insert('event_assignment', {
                'family_id': familyId,
                'event_id': 0,
                'event_name': 'Previous Debt',
                'is_paid': 0,
                'remaining': debtAmount,
                'is_converted': 0,
              });
            } else {
              // Update existing "Previous Debt" assignment
              final currentRemaining =
                  prevDebtAssignment.first['remaining'] as double;
              await txn.update(
                'event_assignment',
                {'remaining': currentRemaining + debtAmount, 'is_paid': 0},
                where: 'family_id = ? AND event_id = 0',
                whereArgs: [familyId],
              );
            }

            // Update the initial_debt column in the family table
            await txn.rawUpdate(
              'UPDATE family SET initial_debt = initial_debt + ? WHERE family_id = ?',
              [debtAmount, familyId],
            );
          }

          // Mark all assignments for this event as converted
          await txn.update(
            'event_assignment',
            {'is_converted': 1},
            where: 'event_id = ?',
            whereArgs: [eventId],
          );

          // Mark the event itself as converted
          await txn.update(
            'events',
            {'converted': 1},
            where: 'event_id = ?',
            whereArgs: [eventId],
          );

          // Insert conversion record into convert_history table
          final eventName = event['event_name'] as String? ?? 'Unknown Event';
          final eventDate = event['event_date'] as String? ??
              DateTime.now().toIso8601String();
          await txn.insert('convert_history', {
            'event_id': eventId,
            'event_name': eventName,
            'creation_date': eventDate,
            'converted_date': DateTime.now().toIso8601String(),
          });

          // Count unique families for this event
          Set<String> uniqueFamilies = familyDebtMap.keys.toSet();
          familiesUpdated += uniqueFamilies.length;
          totalDebtMoved += totalEventAmount;
        }

        // Log the operation
        final logDate = DateTime.now().toIso8601String();
        await txn.insert('log', {
          'date': logDate,
          'action': 'convert_selected_events_to_debt',
          'details':
              'Converted ${selectedEvents.length} selected events older than $months months to Previous Debt. Affected $familiesUpdated family assignments, total amount: ₹${totalDebtMoved.toStringAsFixed(2)}'
        });

        // Show results in a dialog if any conversions were made
        if (mounted && totalDebtMoved > 0) {
          Future.delayed(Duration.zero, () {
            _showConversionResultDialog(familiesUpdated, totalDebtMoved);
          });
        }
      });

      // Refresh the events list
      await _loadEvents();
    } catch (e, stackTrace) {
      if (kDebugMode) {
        developer.log('Error converting selected events to debt: $e',
            name: 'EventsScreen');
        developer.log('Stack trace: $stackTrace', name: 'EventsScreen');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Method to convert old unpaid events to debt (kept for reference, but now unused)
  Future<void> _convertOldEventsToDebt(int months) async {
    setState(() => _isLoading = true);

    try {
      // Calculate the cutoff date based on selected months
      final cutoffDate = DateTime.now().subtract(Duration(days: months * 30));

      final db = await _databaseService.database;

      // Begin a transaction for atomicity
      await db.transaction((txn) async {
        // 1. Find all unpaid events that are older than the cutoff date and group by family
        final eventsQuery = '''
        SELECT 
          ea.family_id, 
          f.head_name,
          SUM(ea.remaining) as total_debt 
        FROM 
          event_assignment ea
        JOIN 
          events e ON ea.event_id = e.event_id
        JOIN
          family f ON ea.family_id = f.family_id
        WHERE 
          ea.is_paid = 0 
          AND e.event_date < ? 
          AND e.event_id != 0  -- Exclude the "Previous Debt" event
          AND ea.is_converted = 0  -- Only include events that haven't been converted yet
          AND e.event_name != 'Previous Debt'  -- Explicitly exclude Previous Debt events
        GROUP BY 
          ea.family_id
        HAVING
          total_debt > 0  -- Only include families with actual debt to convert
        ''';

        final List<Map<String, dynamic>> familiesWithDebt =
            await txn.rawQuery(eventsQuery, [cutoffDate.toIso8601String()]);

        // Track the details for the confirmation message
        int familiesUpdated = 0;
        double totalDebtMoved = 0;

        // 2. For each family, update their event_assignment for "Previous Debt" event
        for (final familyData in familiesWithDebt) {
          final String familyId = familyData['family_id'];
          final double debtAmount = familyData['total_debt'];

          if (debtAmount <= 0) continue;

          // Check if "Previous Debt" event_assignment exists for this family
          final prevDebtAssignment = await txn.query(
            'event_assignment',
            where: 'family_id = ? AND event_id = 0',
            whereArgs: [familyId],
          );

          if (prevDebtAssignment.isEmpty) {
            // Create a new "Previous Debt" assignment for this family if it doesn't exist
            await txn.insert('event_assignment', {
              'family_id': familyId,
              'event_id': 0,
              'event_name': 'Previous Debt',
              'is_paid': 0,
              'remaining': debtAmount,
              'is_converted': 0,
            });
          } else {
            // Update existing "Previous Debt" assignment by adding to the remaining amount
            final currentRemaining =
                prevDebtAssignment.first['remaining'] as double;
            await txn.update(
              'event_assignment',
              {'remaining': currentRemaining + debtAmount, 'is_paid': 0},
              where: 'family_id = ? AND event_id = 0',
              whereArgs: [familyId],
            );
          }

          // Update the initial_debt column in the family table
          await txn.rawUpdate(
            'UPDATE family SET initial_debt = initial_debt + ? WHERE family_id = ?',
            [debtAmount, familyId],
          );

          // Mark the old events as converted without changing the remaining amount
          await txn.rawUpdate('''
            UPDATE event_assignment 
            SET is_converted = 1
            WHERE family_id = ? 
              AND event_id IN (
                SELECT e.event_id 
                FROM events e 
                WHERE e.event_date < ? 
                  AND e.event_id != 0
              )
          ''', [familyId, cutoffDate.toIso8601String()]);

          // Update the events table to mark events as converted
          await txn.rawUpdate('''
            UPDATE events 
            SET converted = 1
            WHERE event_date < ? 
              AND event_id != 0
              AND event_id IN (
                SELECT event_id 
                FROM event_assignment 
                WHERE family_id = ? 
              )
          ''', [cutoffDate.toIso8601String(), familyId]);

          familiesUpdated++;
          totalDebtMoved += debtAmount;
        }

        // 2.5. After processing all families, ensure ALL event assignments for converted events are marked as converted
        // This ensures that even paid assignments for converted events are marked as converted
        await txn.rawUpdate('''
          UPDATE event_assignment 
          SET is_converted = 1
          WHERE event_id IN (
            SELECT event_id 
            FROM events 
            WHERE converted = 1 
              AND event_date < ?
              AND event_id != 0
          )
        ''', [cutoffDate.toIso8601String()]);

        // 2.6. Insert records into convert_history for all converted events
        final convertedEvents = await txn.query(
          'events',
          where: 'converted = 1 AND event_date < ? AND event_id != 0',
          whereArgs: [cutoffDate.toIso8601String()],
        );

        for (final event in convertedEvents) {
          // Check if this event is already in convert_history to avoid duplicates
          final existingRecord = await txn.query(
            'convert_history',
            where: 'event_id = ?',
            whereArgs: [event['event_id']],
            limit: 1,
          );

          if (existingRecord.isEmpty) {
            await txn.insert('convert_history', {
              'event_id': event['event_id'],
              'event_name': event['event_name'],
              'creation_date': event['event_date'],
              'converted_date': DateTime.now().toIso8601String(),
            });
          }
        }

        // 3. Log the operation
        final logDate = DateTime.now().toIso8601String();
        await txn.insert('log', {
          'date': logDate,
          'action': 'convert_events_to_debt',
          'details':
              'Converted events older than $months months to Previous Debt event. Affected $familiesUpdated families, total amount: ₹${totalDebtMoved.toStringAsFixed(2)}'
        });

        // Show results in a dialog if any conversions were made
        if (mounted && familiesUpdated > 0) {
          // Will show dialog after loading completes
          Future.delayed(Duration.zero, () {
            _showConversionResultDialog(familiesUpdated, totalDebtMoved);
          });
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'No eligible unpaid events found older than $months months'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      });

      // 4. Refresh the events list
      await _loadEvents();
    } catch (e, stackTrace) {
      if (kDebugMode) {
        developer.log('Error converting events to debt: $e',
            name: 'EventsScreen');
      }
      if (kDebugMode) {
        developer.log('Stack trace: $stackTrace', name: 'EventsScreen');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Show results dialog after conversion
  void _showConversionResultDialog(int familiesCount, double totalAmount) {
    showDialog(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Icon(
              Icons.check_circle,
              color: Colors.green,
              size: 24,
            ),
            const SizedBox(width: 10),
            Text(
              _translate('conversionComplete'),
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: Colors.green.shade700,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _translate('conversionSuccess'),
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildResultRow(
                      _translate('familiesUpdated'), '$familiesCount'),
                  const SizedBox(height: 8),
                  _buildResultRow(
                      _translate('totalAmountAdded'),
                      NumberFormat.currency(symbol: '₹', decimalDigits: 2)
                          .format(totalAmount)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _translate('debtAddedMessage'),
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.pop(context),
            child: Text(
              _translate('ok'),
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper method for the result dialog
  Widget _buildResultRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.indigo.shade700,
          ),
        ),
      ],
    );
  }
}
