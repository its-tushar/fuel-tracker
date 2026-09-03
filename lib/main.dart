import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_config.dart';
import 'auth_gate.dart';
import 'home_screen.dart';
import 'analysis_screen.dart';
import 'history_screen.dart';
import 'service_screen.dart';
import 'custom_widgets.dart';
import 'log_refueling_screen.dart';

Future<void> main() async {
  // Catches errors thrown outside the widget tree (e.g. during app startup,
  // in a Future that nothing else awaits). Combined with FlutterError.onError
  // below, this is the app's only source of crash visibility today -- there
  // is no Crashlytics/Sentry wired up yet, so both handlers currently just
  // log; plug a real crash-reporting SDK's report call in here when one is
  // added.
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    final previousOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      debugPrint('Uncaught Flutter error: ${details.exceptionAsString()}');
      previousOnError?.call(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('Uncaught platform error: $error\n$stack');
      return true;
    };

    var supabaseReady = true;
    if (AppConfig.hasSupabaseConfig) {
      try {
        await Supabase.initialize(
          url: AppConfig.supabaseUrl,
          publishableKey: AppConfig.supabasePublishableKey,
        );
      } catch (e) {
        debugPrint('Supabase.initialize failed: $e');
        supabaseReady = false;
      }
    }

    runApp(FuelTrackerApp(supabaseInitError: !supabaseReady));
  }, (error, stack) {
    debugPrint('Uncaught zone error: $error\n$stack');
  });
}

class FuelTrackerApp extends StatelessWidget {
  final bool supabaseInitError;

  const FuelTrackerApp({super.key, this.supabaseInitError = false});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Fuel Tracker',
      restorationScopeId: 'fuel_tracker_app',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kBackgroundColor,
        primaryColor: kPrimaryColor,
        colorScheme: const ColorScheme.dark(
          primary: kPrimaryColor,
          secondary: kSecondaryColor,
          surface: kCardColor,
          onSurface: kTextColor,
        ),
        fontFamily: 'Roboto',
      ),
      home: supabaseInitError
          ? const _StartupErrorScreen()
          : const AuthGate(child: MainNavigationWrapper()),
    );
  }
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: Colors.redAccent, size: 40),
                const SizedBox(height: 16),
                const Text('Could not start Fuel Tracker',
                    style: TextStyle(
                        color: kTextColor,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text(
                  'The backend connection failed to initialize. Please close and reopen the app; if this keeps happening, check your internet connection.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: kSubTextColor),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MainNavigationWrapper extends StatefulWidget {
  const MainNavigationWrapper({super.key});

  @override
  State<MainNavigationWrapper> createState() => _MainNavigationWrapperState();
}

class _MainNavigationWrapperState extends State<MainNavigationWrapper> {
  int _selectedIndex = 0;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _openLogRefuelingSheet() async {
    // HomeScreen (and every other screen) listens to fuelLogsVersion
    // directly and refreshes itself once addFuelLog() bumps it -- no
    // manual rebuild/refresh plumbing needed here.
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: const LogRefuelingScreen(),
      ),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Refueling logged successfully!'),
            backgroundColor: Colors.green),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          HomeScreen(onNavigateToAnalysis: () => _onItemTapped(1)),
          const AnalysisScreen(),
          const ServiceScreen(),
          const HistoryScreen(),
        ],
      ),
      bottomNavigationBar: CustomBottomNavigationBar(
        selectedIndex: _selectedIndex,
        onItemTapped: _onItemTapped,
        onAddTapped: _openLogRefuelingSheet,
      ),
    );
  }
}
