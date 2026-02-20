/*
 * PARENT MONITOR APP - Modern UI with Animations
 * ==============================================
 * Complete monitoring solution with beautiful animations
 */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'firebase_options.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:animate_do/animate_do.dart';

import 'blocs/auth/auth_bloc.dart';
import 'blocs/children/children_bloc.dart';
import 'services/firebase_service.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'theme/app_theme.dart';
import 'blocs/theme/theme_cubit.dart';

import 'services/config_service.dart';
import 'screens/setup/setup_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  
  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  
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
      runApp(const ParentMonitorApp());
  } else {
      // Fallback: Try using the built-in DefaultFirebaseOptions (google-services.json values)
      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        // If successful, run the app normaly
        runApp(const ParentMonitorApp());
      } catch (e) {
        // If default init fails (e.g. missing file/config), THEN show Setup
        print("Default Firebase Init failed: $e. Launching Setup.");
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
          title: 'Parent Monitor Setup',
          debugShowCheckedModeBanner: false,
           theme: AppTheme.lightTheme,
           darkTheme: AppTheme.darkTheme,
           themeMode: ThemeMode.dark,
          home: const SetupScreen(),
        );
      },
    );
  }
}

class ParentMonitorApp extends StatelessWidget {
  const ParentMonitorApp({super.key});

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
          ],
            child: MultiBlocProvider(
              providers: [
                BlocProvider(
                  create: (context) => AuthBloc(context.read<FirebaseService>())
                    ..add(AppStarted()),
                ),
                BlocProvider(
                  create: (context) => ChildrenBloc(context.read<FirebaseService>()),
                ),
                BlocProvider(
                  create: (context) => ThemeCubit(),
                ),
              ],
              child: BlocBuilder<ThemeCubit, ThemeMode>(
                builder: (context, themeMode) {
                  return MaterialApp(
                    title: 'Parent Monitor',
                    debugShowCheckedModeBanner: false,
                    theme: AppTheme.lightTheme,
                    darkTheme: AppTheme.darkTheme,
                    themeMode: themeMode,
                    home: const AppNavigator(),
                  );
                },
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
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is AuthInitial || state is AuthLoading) {
          return const SplashScreen();
        } else if (state is Authenticated) {
          return FadeIn(
            duration: const Duration(milliseconds: 500),
            child: const DashboardScreen(),
          );
        } else {
          return FadeIn(
            duration: const Duration(milliseconds: 500),
            child: const LoginScreen(),
          );
        }
      },
    );
  }
}
