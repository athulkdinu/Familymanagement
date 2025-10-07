import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/database_provider.dart';
import 'providers/language_provider.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'services/database_service.dart';
import 'services/log_service.dart';

// LogService instance
final LogService _logService = LogService();

// Custom error handler to log errors
void _errorHandler(FlutterErrorDetails details) {
  FlutterError.dumpErrorToConsole(details);
  developer.log(
    'FLUTTER ERROR',
    name: 'AppError',
    error: details.exception,
    stackTrace: details.stack,
  );

  // Log to file if configured
  _logService.log(
    'FLUTTER ERROR',
    name: 'AppError',
    error: details.exception,
    stackTrace: details.stack,
  );

  // Print the error to the console in a more visible format
  print('====================== ERROR ======================');
  print('ERROR: ${details.exception}');
  print('STACK TRACE: ${details.stack}');
  print('==================================================');
}

void main() async {
  // Set up custom error handling
  FlutterError.onError = _errorHandler;

  // Catch errors that happen during initialization
  try {
    // Ensure binding is initialized before anything else
    WidgetsFlutterBinding.ensureInitialized();

    developer.log('Application starting', name: 'App');
    _logService.log('Application starting', name: 'App');
    print('Starting Family Manager application');

    // Initialize database
    final dbService = DatabaseService();
    await dbService.database; // Wait for database to initialize

    // Print database location
    final dbPath = await dbService.databasePath;
    print('Database file location: $dbPath');
    _logService.log('Database file location: $dbPath', name: 'App');

    // Store the current zone
    final currentZone = Zone.current;

    // Run the app in the same zone as initialization
    runZonedGuarded(
      () {
        // This ensures we run in the same zone as the initialization
        currentZone.run(() {
          runApp(const MyApp());
        });
      },
      (error, stackTrace) {
        print('====================== UNCAUGHT ERROR ======================');
        print('ERROR: $error');
        print('STACK TRACE: $stackTrace');
        print('===========================================================');
        developer.log(
          'UNCAUGHT ERROR',
          name: 'AppError',
          error: error,
          stackTrace: stackTrace,
        );

        // Log to file if configured
        _logService.log(
          'UNCAUGHT ERROR',
          name: 'AppError',
          error: error,
          stackTrace: stackTrace,
        );
      },
    );
  } catch (e, stackTrace) {
    print('====================== INITIALIZATION ERROR ======================');
    print('ERROR: $e');
    print('STACK TRACE: $stackTrace');
    print('================================================================');
    developer.log(
      'INITIALIZATION ERROR',
      name: 'AppError',
      error: e,
      stackTrace: stackTrace,
    );

    // Log to file if configured
    _logService.log(
      'INITIALIZATION ERROR',
      name: 'AppError',
      error: e,
      stackTrace: stackTrace,
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => DatabaseProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
      ],
      child: MaterialApp(
        title: 'Family Manager',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
          cardTheme: CardThemeData(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            filled: true,
            fillColor: Colors.grey[50],
          ),
        ),
        // Add error reporting page in debug mode
        builder: (context, child) {
          if (kDebugMode) {
            ErrorWidget.builder = (FlutterErrorDetails details) {
              return Scaffold(
                appBar: AppBar(
                  backgroundColor: Colors.red,
                  title: const Text('Error'),
                ),
                body: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'An error occurred:',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      Text(details.exception.toString()),
                      const SizedBox(height: 16),
                      const Text(
                        'Stack Trace:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: SingleChildScrollView(
                          child: Text(
                            details.stack.toString(),
                            style: const TextStyle(fontFamily: 'monospace'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            };
          }
          return child!;
        },
        home: Builder(
          builder: (context) {
            final isAuthenticated =
                context.watch<AuthProvider>().isAuthenticated;
            return isAuthenticated
                ? const DashboardScreen()
                : const LoginScreen();
          },
        ),
      ),
    );
  }
}
