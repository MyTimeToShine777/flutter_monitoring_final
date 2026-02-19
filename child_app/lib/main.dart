/*
 * CHILD DEVICE MONITOR - Auto-Start & Persistence
 * ===============================================
 * Automatically starts on boot and maintains persistent connection
 */

import 'dart:isolate';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'firebase_options.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart'; // Keep this import
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'blocs/auth/auth_bloc.dart';
import 'blocs/auth/auth_event.dart';
import 'blocs/auth/auth_state.dart';
import 'blocs/tracking/tracking_bloc.dart';
import 'services/firebase_service.dart';
import 'services/tracking_service.dart';
import 'services/boot_receiver.dart';
import 'screens/splash_screen.dart';
import 'screens/pairing_screen.dart';
import 'screens/status_screen.dart';
import 'theme/app_theme.dart';

import 'services/config_service.dart';
import 'screens/setup/setup_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Request auto-start permission (for some OEMs)
  // await BootReceiver.requestAutoStartPermission(); // Move this after config/init

  // Load Config
  await ConfigService.loadConfig();

  if (ConfigService.isConfigured && ConfigService.firebaseApiKey != null) {
      await Firebase.initializeApp(
        options: FirebaseOptions(
           apiKey: ConfigService.firebaseApiKey!,
           appId: ConfigService.firebaseAppId!,
           messagingSenderId: ConfigService.firebaseMessagingSenderId!,
           projectId: ConfigService.firebaseProjectId!,
           storageBucket: ConfigService.firebaseStorageBucket!,
        ),
      );
      
      await BootReceiver.requestAutoStartPermission();
      runApp(const DeviceMonitorApp());
  } else {
      // Fallback: Try using the built-in DefaultFirebaseOptions
      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        await BootReceiver.requestAutoStartPermission();
        runApp(const DeviceMonitorApp());
      } catch (e) {
        runApp(const SetupApp());
      }
  }
}

class SetupApp extends StatelessWidget {
  const SetupApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp(
          title: 'Device Monitor Setup',
          debugShowCheckedModeBanner: false,
           theme: AppTheme.lightTheme,
           darkTheme: AppTheme.darkTheme,
           themeMode: ThemeMode.system,
          home: const SetupScreen(),
        );
      },
    );
  }
}

class DeviceMonitorApp extends StatelessWidget {
  const DeviceMonitorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MultiRepositoryProvider(
          providers: [
            RepositoryProvider(create: (_) => FirebaseService()),
            RepositoryProvider(create: (_) => TrackingService()),
          ],
          child: MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (context) => ChildAuthBloc(
                  context.read<FirebaseService>(), // Pass the service here
                )..add(const ChildAuthCheckRequested()),
              ),
              BlocProvider(
                create: (context) => TrackingBloc(),
              ),
            ],
            child: MaterialApp(
              title: 'Device Monitor',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: ThemeMode.system,
              home: const AppNavigator(),
            ),
          ),
        );
      },
    );
  }
}

class AppNavigator extends StatelessWidget {
  const AppNavigator({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChildAuthBloc, ChildAuthState>(
      builder: (context, state) {
        if (state.status == ChildAuthStatus.initial ||
            state.status == ChildAuthStatus.loading) {
          return const ChildSplashScreen();
        } else if (state.status == ChildAuthStatus.authenticated &&
            state.isPaired) {
          return const StatusScreen();
        } else {
          return const PairingScreen();
        }
      },
    );
  }
}
