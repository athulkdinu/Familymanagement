import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/database_service.dart';
import '../services/backup_service.dart';
import '../services/log_service.dart';
import '../providers/auth_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../utils/keyboard_navigation_helper.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isLoading = false;
  String? _dbPath;
  String? _logPath;
  final DatabaseService _databaseService = DatabaseService();
  final BackupService _backupService = BackupService();
  final LogService _logService = LogService();
  final _keyboardHelper = KeyboardNavigationHelper();

  // Focus management
  final FocusNode _mainFocusNode = FocusNode();
  final List<FocusNode> _buttonFocusNodes = [];

  @override
  void initState() {
    super.initState();
    _loadDbPath();
    _loadLogPath();
    _initializeFocusNodes();
    _keyboardHelper.initialize(buttonCount: 8, textFieldCount: 0);
  }

  void _initializeFocusNodes() {
    // Initialize focus nodes for main action buttons
    for (int i = 0; i < 8; i++) {
      _buttonFocusNodes.add(FocusNode());
    }
  }

  @override
  void dispose() {
    _mainFocusNode.dispose();
    for (final focusNode in _buttonFocusNodes) {
      focusNode.dispose();
    }
    _keyboardHelper.dispose();
    super.dispose();
  }

  Future<void> _loadDbPath() async {
    setState(() => _isLoading = true);
    try {
      _dbPath = await _databaseService.databasePath;
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadLogPath() async {
    try {
      _logPath = await _logService.getLogFilePath();
    } catch (e) {
      // Error loading log path: $e
    }
  }

  void _onButtonActivated(int buttonIndex) {
    // Trigger the button action based on the button index
    switch (buttonIndex) {
      case 0:
        _resetDatabase();
        break;
      case 1:
        _backupDatabase();
        break;
      case 2:
        _restoreDatabase();
        break;
      case 3:
        _configureLogFile();
        break;
      case 4:
        _openLogFile();
        break;
      case 5:
        // SBI Bank button action
        _setSBIBankAmount();
        break;
      case 6:
        // Cooperative Bank button action
        _setCooperativeBankAmount();
        break;
      case 7:
        _showUsernameChangeDialog(context);
        break;
    }
  }

  Future<void> _setSBIBankAmount() async {
    final isEmpty = await _databaseService.isBankMonthlyEmpty('SBI');
    if (!isEmpty) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(
              'Initial Amount Exists',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: Colors.indigo.shade700,
              ),
            ),
            content: const Text(
              'The initial SBI bank amount has already been set. You cannot modify it once set.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
      return;
    }

    if (mounted) {
      final amount = await showDialog<double>(
        context: context,
        builder: (context) => _InitialAmountDialog(
          title: 'Set Initial SBI Bank Amount',
        ),
      );

      if (amount != null) {
        await _databaseService.setInitialBankAmount(amount, 'SBI');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Initial SBI bank amount set successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    }
  }

  Future<void> _setCooperativeBankAmount() async {
    final isEmpty = await _databaseService.isBankMonthlyEmpty('Cooperative');
    if (!isEmpty) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(
              'Initial Amount Exists',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: Colors.indigo.shade700,
              ),
            ),
            content: const Text(
              'The initial Cooperative bank amount has already been set. You cannot modify it once set.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
      return;
    }

    if (mounted) {
      final amount = await showDialog<double>(
        context: context,
        builder: (context) => _InitialAmountDialog(
          title: 'Set Initial Cooperative Bank Amount',
        ),
      );

      if (amount != null) {
        await _databaseService.setInitialBankAmount(amount, 'Cooperative');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Initial Cooperative bank amount set successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    }
  }

  Future<void> _resetDatabase() async {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Reset Database',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: Colors.indigo.shade700,
          ),
        ),
        content: const Text(
          'This will delete all your data and create empty tables. This action cannot be undone. Are you sure you want to continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            style: TextButton.styleFrom(
              foregroundColor: Colors.grey.shade700,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);
              await _performDatabaseReset();
            },
            child: Text(
              'Reset',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _performDatabaseReset() async {
    setState(() => _isLoading = true);

    try {
      // Close the database
      final db = await _databaseService.database;
      await db.close();

      // Delete the database file
      if (_dbPath != null) {
        final file = File(_dbPath!);
        if (await file.exists()) {
          await file.delete();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Database file deleted')),
            );
          }
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Database reset successful. Please restart the app.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error resetting database: $e'),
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

  Future<void> _backupDatabase() async {
    setState(() => _isLoading = true);

    try {
      final savedPath = await _backupService.exportDatabaseToExcel();

      if (mounted) {
        if (savedPath != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Database backed up to: $savedPath'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 5),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Backup cancelled or failed'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error backing up database: $e'),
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

  Future<void> _restoreDatabase() async {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Restore Database',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: Colors.indigo.shade700,
          ),
        ),
        content: const Text(
          'This will replace your current database with the one from the backup file. Your current data will be lost. Are you sure you want to continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            style: TextButton.styleFrom(
              foregroundColor: Colors.grey.shade700,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade600,
              foregroundColor: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);
              await _performDatabaseRestore();
            },
            child: Text(
              'Restore',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _performDatabaseRestore() async {
    setState(() => _isLoading = true);

    try {
      final success = await _backupService.importDatabaseFromExcel();

      if (mounted) {
        if (success) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (BuildContext dialogContext) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    color: Colors.green,
                    size: 28,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Restoration Complete',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        color: Colors.green.shade700,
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
                    'Database has been restored successfully.',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w500,
                      fontSize: 15,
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
                            'You must restart the app now for changes to take effect.',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w500,
                              fontSize: 14,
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
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade600,
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                  ),
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(
                    'Understood',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Restore cancelled or failed'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error restoring database: $e'),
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

  // Configure log file location
  Future<void> _configureLogFile() async {
    // Ask user to select a log file location
    final result = await FilePicker.platform.saveFile(
      dialogTitle: 'Select Log File Location',
      fileName: 'family_manager_log.txt',
      type: FileType.custom,
      allowedExtensions: ['txt', 'log'],
    );

    if (result != null) {
      setState(() => _isLoading = true);
      try {
        // Set the log file path
        final success = await _logService.setLogFilePath(result);

        if (success) {
          setState(() {
            _logPath = result;
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Log file location set successfully'),
                backgroundColor: Colors.green,
              ),
            );

            // Test log
            _logService.log('Log file configured successfully',
                name: 'Settings');
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Failed to set log file location'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error setting log file: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  // Open log file
  Future<void> _openLogFile() async {
    if (_logPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No log file configured'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final file = File(_logPath!);
    if (!file.existsSync()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Log file does not exist'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // On Windows, open with default text editor
    try {
      await Process.start('cmd', ['/c', 'start', '', _logPath!]);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Opening log file...'),
          backgroundColor: Colors.blue,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to open log file: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showUsernameChangeDialog(BuildContext context) {
    final newUsernameController = TextEditingController();
    final currentUser = context.read<AuthProvider>().currentUsername;
    newUsernameController.text = currentUser;
    final formKey = GlobalKey<FormState>();
    final FocusNode usernameFocusNode = FocusNode();
    final FocusNode submitButtonFocusNode = FocusNode();

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return RawKeyboardListener(
          focusNode: FocusNode(),
          onKey: (RawKeyEvent event) {
            if (event is RawKeyDownEvent) {
              switch (event.logicalKey) {
                case LogicalKeyboardKey.enter:
                case LogicalKeyboardKey.numpadEnter:
                  if (formKey.currentState!.validate()) {
                    context.read<AuthProvider>().changeUsername(
                          newUsernameController.text,
                        );
                    Navigator.pop(dialogContext);
                  }
                  break;
                case LogicalKeyboardKey.arrowDown:
                  if (usernameFocusNode.hasFocus) {
                    submitButtonFocusNode.requestFocus();
                  }
                  break;
                case LogicalKeyboardKey.arrowUp:
                  if (submitButtonFocusNode.hasFocus) {
                    usernameFocusNode.requestFocus();
                  }
                  break;
              }
            }
          },
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              'Change Custom Username',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: Colors.blue.shade600,
              ),
            ),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: newUsernameController,
                    decoration: InputDecoration(
                      labelText: 'New Custom Username',
                      prefixIcon: Icon(Icons.person_outline,
                          color: Colors.blue.shade600),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a username';
                      }
                      if (value.trim().length < 3) {
                        return 'Username must be at least 3 characters';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.grey.shade700,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  'Cancel',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade600,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                onPressed: () async {
                  if (formKey.currentState!.validate()) {
                    final success =
                        await context.read<AuthProvider>().changeUsername(
                              newUsernameController.text,
                            );

                    if (success && mounted) {
                      Navigator.pop(dialogContext);
                      final scaffoldMessenger = ScaffoldMessenger.of(context);
                      scaffoldMessenger.showSnackBar(
                        const SnackBar(
                          content: Text('Username changed successfully'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } else if (mounted) {
                      final scaffoldMessenger = ScaffoldMessenger.of(context);
                      scaffoldMessenger.showSnackBar(
                        const SnackBar(
                          content: Text('Failed to change username'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
                child: Text(
                  'Change Custom Username',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showPasswordResetDialog(BuildContext context) {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool obscureCurrentPassword = true;
    bool obscureNewPassword = true;
    bool obscureConfirmPassword = true;

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'Change Custom Password',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  color: Colors.orange.shade600,
                ),
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Current Password
                    TextFormField(
                      controller: currentPasswordController,
                      obscureText: obscureCurrentPassword,
                      decoration: InputDecoration(
                        labelText: 'Current Password',
                        hintText: 'Enter current or emergency password',
                        prefixIcon: Icon(Icons.lock_outline,
                            color: Colors.orange.shade600),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscureCurrentPassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                            color: Colors.grey.shade600,
                          ),
                          onPressed: () {
                            setState(() {
                              obscureCurrentPassword = !obscureCurrentPassword;
                            });
                          },
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter current password';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // New Password
                    TextFormField(
                      controller: newPasswordController,
                      obscureText: obscureNewPassword,
                      decoration: InputDecoration(
                        labelText: 'New Password',
                        prefixIcon: Icon(Icons.lock_outline,
                            color: Colors.orange.shade600),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscureNewPassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                            color: Colors.grey.shade600,
                          ),
                          onPressed: () {
                            setState(() {
                              obscureNewPassword = !obscureNewPassword;
                            });
                          },
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter new password';
                        }
                        if (value.length < 8) {
                          return 'Password must be at least 8 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Confirm New Password
                    TextFormField(
                      controller: confirmPasswordController,
                      obscureText: obscureConfirmPassword,
                      decoration: InputDecoration(
                        labelText: 'Confirm New Password',
                        prefixIcon: Icon(Icons.lock_outline,
                            color: Colors.orange.shade600),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscureConfirmPassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                            color: Colors.grey.shade600,
                          ),
                          onPressed: () {
                            setState(() {
                              obscureConfirmPassword = !obscureConfirmPassword;
                            });
                          },
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please confirm new password';
                        }
                        if (value != newPasswordController.text) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.grey.shade700,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange.shade600,
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                  ),
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      final success =
                          await context.read<AuthProvider>().changePassword(
                                currentPasswordController.text,
                                newPasswordController.text,
                              );

                      if (success && mounted) {
                        Navigator.pop(dialogContext);
                        if (mounted) {
                          final scaffoldMessenger =
                              ScaffoldMessenger.of(context);
                          scaffoldMessenger.showSnackBar(
                            const SnackBar(
                              content: Text('Password changed successfully'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      } else if (mounted) {
                        final scaffoldMessenger = ScaffoldMessenger.of(context);
                        scaffoldMessenger.showSnackBar(
                          const SnackBar(
                            content: Text('Current password is incorrect'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  },
                  child: Text(
                    'Change Custom Password',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Colors.indigo.shade700;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Settings',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _keyboardHelper.wrapWithKeyboardListener(
        onButtonActivated: _onButtonActivated,
        onTextFieldActivated: (int index) {
          // Handle text field activation
        },
        onEscape: () {
          if (Navigator.canPop(context)) Navigator.pop(context);
        },
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                primaryColor.withValues(alpha: 0.05),
                Colors.white,
              ],
            ),
          ),
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Bank Settings Section
                      _buildSectionTitle('Bank Settings'),
                      const SizedBox(height: 16),
                      _buildInitialBankAmountCard(),
                      const SizedBox(height: 24),

                      // Database Settings Section
                      _buildSectionTitle('Database Settings'),
                      const SizedBox(height: 16),
                      _buildDatabaseCard(),
                      const SizedBox(height: 24),

                      // Backup Settings Section
                      _buildSectionTitle('Backup Settings'),
                      const SizedBox(height: 16),
                      _buildBackupCard(),
                      const SizedBox(height: 24),

                      // Log Settings Section
                      _buildSectionTitle('Log Settings'),
                      const SizedBox(height: 16),
                      _buildLogCard(),
                      const SizedBox(height: 24),

                      // Account Settings Section
                      _buildSectionTitle('Account Settings'),
                      const SizedBox(height: 16),
                      _buildAccountCard(),

                      // Developer Information Section
                      _buildSectionTitle('Developer Information'),
                      const SizedBox(height: 16),
                      _buildDeveloperInfoCard(),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.poppins(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: Colors.indigo.shade700,
      ),
    );
  }

  Widget _buildInitialBankAmountCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Initial Bank Amounts',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.indigo.shade700,
              ),
            ),
            const SizedBox(height: 16),
            // SBI Bank
            Text(
              'SBI Bank',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 8),
            _keyboardHelper.buildFocusedButton(
              index: 5,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final isEmpty =
                      await _databaseService.isBankMonthlyEmpty('SBI');
                  if (!isEmpty) {
                    if (mounted) {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text(
                            'Initial Amount Exists',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                              color: Colors.indigo.shade700,
                            ),
                          ),
                          content: const Text(
                            'The initial SBI bank amount has already been set. You cannot modify it once set.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('OK'),
                            ),
                          ],
                        ),
                      );
                    }
                    return;
                  }

                  if (mounted) {
                    final amount = await showDialog<double>(
                      context: context,
                      builder: (context) => _InitialAmountDialog(
                        title: 'Set Initial SBI Bank Amount',
                      ),
                    );

                    if (amount != null) {
                      await _databaseService.setInitialBankAmount(
                          amount, 'SBI');
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                'Initial SBI bank amount set successfully'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    }
                  }
                },
                icon: const Icon(Icons.account_balance),
                label: const Text('Set Initial SBI Amount'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo.shade700,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Cooperative Bank
            Text(
              'Cooperative Bank',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 8),
            _keyboardHelper.buildFocusedButton(
              index: 6,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final isEmpty =
                      await _databaseService.isBankMonthlyEmpty('Cooperative');
                  if (!isEmpty) {
                    if (mounted) {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text(
                            'Initial Amount Exists',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                              color: Colors.indigo.shade700,
                            ),
                          ),
                          content: const Text(
                            'The initial Cooperative bank amount has already been set. You cannot modify it once set.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('OK'),
                            ),
                          ],
                        ),
                      );
                    }
                    return;
                  }

                  if (mounted) {
                    final amount = await showDialog<double>(
                      context: context,
                      builder: (context) => _InitialAmountDialog(
                        title: 'Set Initial Cooperative Bank Amount',
                      ),
                    );

                    if (amount != null) {
                      await _databaseService.setInitialBankAmount(
                          amount, 'Cooperative');
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                'Initial Cooperative bank amount set successfully'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    }
                  }
                },
                icon: const Icon(Icons.account_balance),
                label: const Text('Set Initial Cooperative Amount'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo.shade700,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDatabaseCard() {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      shadowColor: Colors.black.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.indigo.shade700.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.storage_rounded,
                    color: Colors.indigo.shade700,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  'Database Information',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.indigo.shade700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.grey.shade200,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Database Path',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _dbPath ?? 'Loading...',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Focus(
              focusNode:
                  _buttonFocusNodes.isNotEmpty ? _buttonFocusNodes[0] : null,
              child: Builder(
                builder: (context) {
                  final bool isFocused = Focus.of(context).hasFocus;
                  return Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: isFocused
                          ? Border.all(color: Colors.blue.shade500, width: 2)
                          : null,
                    ),
                    child: ElevatedButton.icon(
                      onPressed: _resetDatabase,
                      icon: const Icon(Icons.refresh, color: Colors.white),
                      label: Text(
                        'Reset Database & Reinitialize',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade600,
                        foregroundColor: Colors.white,
                        elevation: 3,
                        shadowColor: Colors.red.withValues(alpha: 0.3),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackupCard() {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      shadowColor: Colors.black.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade600.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.backup_rounded,
                    color: Colors.blue.shade600,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  'Backup and Restore',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.blue.shade50.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.blue.shade100,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Backup/Restore Information',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Create Excel backups of your database or restore from a previous backup. Backups include all data stored in the application.',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Focus(
                    focusNode: _buttonFocusNodes.length > 1
                        ? _buttonFocusNodes[1]
                        : null,
                    child: Builder(
                      builder: (context) {
                        final bool isFocused = Focus.of(context).hasFocus;
                        return Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: isFocused
                                ? Border.all(
                                    color: Colors.blue.shade500, width: 2)
                                : null,
                          ),
                          child: ElevatedButton.icon(
                            onPressed: _backupDatabase,
                            icon:
                                const Icon(Icons.download, color: Colors.white),
                            label: Text(
                              'Backup to Excel',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade600,
                              foregroundColor: Colors.white,
                              elevation: 3,
                              shadowColor: Colors.green.withValues(alpha: 0.3),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Focus(
                    focusNode: _buttonFocusNodes.length > 2
                        ? _buttonFocusNodes[2]
                        : null,
                    child: Builder(
                      builder: (context) {
                        final bool isFocused = Focus.of(context).hasFocus;
                        return Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: isFocused
                                ? Border.all(
                                    color: Colors.blue.shade500, width: 2)
                                : null,
                          ),
                          child: ElevatedButton.icon(
                            onPressed: _restoreDatabase,
                            icon: const Icon(Icons.upload, color: Colors.white),
                            label: Text(
                              'Restore from Excel',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue.shade600,
                              foregroundColor: Colors.white,
                              elevation: 3,
                              shadowColor: Colors.blue.withValues(alpha: 0.3),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogCard() {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      shadowColor: Colors.black.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade600.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.text_snippet_rounded,
                    color: Colors.teal.shade600,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  'Application Logs',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.teal.shade600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.teal.shade50.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.teal.shade100,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Log File Configuration',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Configure where application logs are stored. All application errors and important events will be saved to this file.',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Current Log File:',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _logPath ?? 'Not configured',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _keyboardHelper.buildFocusedButton(
                    index: 3,
                    child: ElevatedButton.icon(
                      onPressed: _configureLogFile,
                      icon: const Icon(Icons.create_new_folder,
                          color: Colors.white),
                      label: Text(
                        'Configure Log File',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal.shade600,
                        foregroundColor: Colors.white,
                        elevation: 3,
                        shadowColor: Colors.teal.withValues(alpha: 0.3),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _keyboardHelper.buildFocusedButton(
                    index: 4,
                    child: ElevatedButton.icon(
                      onPressed: _logPath == null ? null : _openLogFile,
                      icon: const Icon(Icons.open_in_new, color: Colors.white),
                      label: Text(
                        'Open Log File',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal.shade400,
                        foregroundColor: Colors.white,
                        elevation: 3,
                        shadowColor: Colors.teal.withValues(alpha: 0.3),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        disabledBackgroundColor: Colors.grey.shade400,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccountCard() {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      shadowColor: Colors.black.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.purple.shade600.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.account_circle_rounded,
                    color: Colors.purple.shade600,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  'Account Settings',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.purple.shade600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // // Emergency Credentials Info
            // Container(
            //   padding: const EdgeInsets.all(14),
            //   decoration: BoxDecoration(
            //     color: Colors.red.shade50.withValues(alpha: 0.5),
            //     borderRadius: BorderRadius.circular(10),
            //     border: Border.all(
            //       color: Colors.red.shade100,
            //     ),
            //   ),
            //   child: Column(
            //     crossAxisAlignment: CrossAxisAlignment.start,
            //     children: [
            //       Row(
            //         children: [
            //           Icon(
            //             Icons.emergency_rounded,
            //             color: Colors.red.shade600,
            //             size: 20,
            //           ),
            //           const SizedBox(width: 8),
            //           Text(
            //             'Emergency Login Credentials',
            //             style: GoogleFonts.poppins(
            //               fontWeight: FontWeight.w600,
            //               fontSize: 14,
            //               color: Colors.red.shade800,
            //             ),
            //           ),
            //         ],
            //       ),
            //       const SizedBox(height: 8),
            //       Text(
            //         'Username: admin',
            //         style: GoogleFonts.poppins(
            //           fontSize: 13,
            //           fontWeight: FontWeight.w500,
            //           color: Colors.red.shade700,
            //         ),
            //       ),
            //       const SizedBox(height: 4),
            //       Text(
            //         'Password: aacakd12345',
            //         style: GoogleFonts.poppins(
            //           fontSize: 13,
            //           fontWeight: FontWeight.w500,
            //           color: Colors.red.shade700,
            //         ),
            //       ),
            //       const SizedBox(height: 8),
            //       Text(
            //         'These credentials are always available for emergency access and cannot be changed.',
            //         style: GoogleFonts.poppins(
            //           fontSize: 12,
            //           color: Colors.red.shade600,
            //           fontStyle: FontStyle.italic,
            //         ),
            //       ),
            //     ],
            //   ),
            // ),
            // const SizedBox(height: 16),

            // Current Custom Username Display
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.purple.shade50.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.purple.shade100,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current Custom Username',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Consumer<AuthProvider>(
                    builder: (context, authProvider, child) {
                      return Text(
                        authProvider.currentUsername,
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Colors.purple.shade700,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.blue.shade50.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.blue.shade100,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Custom Account Management',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Change your custom username and password. These are separate from the emergency credentials and can be modified as needed.',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Username and Password Change Buttons in one row
            Row(
              children: [
                Expanded(
                  child: Focus(
                    focusNode: _buttonFocusNodes.length > 7
                        ? _buttonFocusNodes[7]
                        : null,
                    child: Builder(
                      builder: (context) {
                        final bool isFocused = Focus.of(context).hasFocus;
                        return Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: isFocused
                                ? Border.all(
                                    color: Colors.blue.shade500, width: 2)
                                : null,
                          ),
                          child: ElevatedButton.icon(
                            onPressed: () => _showUsernameChangeDialog(context),
                            icon: const Icon(Icons.person_outline,
                                color: Colors.white),
                            label: Text(
                              'Change Username',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue.shade600,
                              foregroundColor: Colors.white,
                              elevation: 3,
                              shadowColor: Colors.blue.withValues(alpha: 0.3),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Focus(
                    focusNode: _buttonFocusNodes.length > 6
                        ? _buttonFocusNodes[6]
                        : null,
                    child: Builder(
                      builder: (context) {
                        final bool isFocused = Focus.of(context).hasFocus;
                        return Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: isFocused
                                ? Border.all(
                                    color: Colors.blue.shade500, width: 2)
                                : null,
                          ),
                          child: ElevatedButton.icon(
                            onPressed: () => _showPasswordResetDialog(context),
                            icon: const Icon(Icons.lock_reset_rounded,
                                color: Colors.white),
                            label: Text(
                              'Change Password',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange.shade600,
                              foregroundColor: Colors.white,
                              elevation: 3,
                              shadowColor: Colors.orange.withValues(alpha: 0.3),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeveloperInfoCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.indigo.shade100,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.code,
                  color: Colors.indigo.shade700,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Text(
                  'Developer Contact',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.indigo.shade700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildContactInfo(
              Icons.person,
              'Developer',
              'Athul K Dinu',
            ),
            const SizedBox(height: 12),
            _buildContactInfo(
              Icons.phone,
              'Contact',
              '+91 9497870298',
            ),
            const SizedBox(height: 12),
            _buildContactInfo(
              Icons.email,
              'Email',
              'athulkdinu@gmail.com',
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.blue.shade100,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.blue.shade700,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Feel free to contact us for any support or assistance. We are here to help you manage your family finances better!',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: Colors.blue.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactInfo(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(
          icon,
          color: Colors.grey.shade600,
          size: 20,
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade600,
              ),
            ),
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade800,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _InitialAmountDialog extends StatefulWidget {
  final String title;

  const _InitialAmountDialog({
    required this.title,
  });

  @override
  State<_InitialAmountDialog> createState() => _InitialAmountDialogState();
}

class _InitialAmountDialogState extends State<_InitialAmountDialog> {
  final _amountController = TextEditingController();

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.title,
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
          color: Colors.indigo.shade700,
        ),
      ),
      content: TextField(
        controller: _amountController,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: 'Amount',
          prefixText: '₹ ',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final amount = double.tryParse(_amountController.text);
            if (amount == null || amount <= 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Please enter a valid amount'),
                  backgroundColor: Colors.red,
                ),
              );
              return;
            }
            Navigator.pop(context, amount);
          },
          child: const Text('Set'),
        ),
      ],
    );
  }
}
