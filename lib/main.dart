// AgriVision NTB - Main Application
// Aplikasi deteksi penyakit tanaman berbasis AI untuk petani NTB

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'config/app_theme.dart';
import 'config/ntb_localizations.dart';
import 'providers/app_provider.dart';
import 'providers/field_provider.dart';
import 'screens/main_navigation.dart';
import 'screens/auth/onboarding_screen.dart';
import 'widgets/common_widgets.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize easy_localization
  await EasyLocalization.ensureInitialized();

  // Initialize date formatting for supported locales
  await initializeDateFormatting('id', null);
  await initializeDateFormatting('en', null);

  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(
    EasyLocalization(
      supportedLocales: const [
        Locale('id'), // Indonesia (default)
        Locale('en'), // English
        Locale('sas'), // Sasak (Lombok)
        Locale('smw'), // Samawa (Sumbawa)
        Locale('mbj'), // Mbojo (Bima)
      ],
      path: 'assets/translations',
      fallbackLocale: const Locale('id'),
      startLocale: const Locale('id'),
      useFallbackTranslations: true,
      child: const AgriVisionApp(),
    ),
  );
}

class AgriVisionApp extends StatelessWidget {
  const AgriVisionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppProvider()..initialize()),
        ChangeNotifierProvider(create: (_) => FieldProvider()),
      ],
      child: Consumer<AppProvider>(
        builder: (context, appProvider, child) {
          return MaterialApp(
            // Key based on locale forces complete rebuild when language changes
            key: ValueKey(context.locale.languageCode),
            title: 'AgriVision NTB',
            debugShowCheckedModeBanner: false,

            // Localization - use custom NTB delegates for local languages
            localizationsDelegates: [
              ...context.localizationDelegates,
              // Custom delegates for Sasak, Samawa, Mbojo
              NTBMaterialLocalizations.delegate,
              NTBCupertinoLocalizations.delegate,
              NTBWidgetsLocalizations.delegate,
              // Standard Flutter delegates
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: context.supportedLocales,
            locale: context.locale,

            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: appProvider.themeMode,
            home: appProvider.isLoading
                ? const SplashScreen()
                : appProvider.currentUser == null
                ? OnboardingScreen()
                : MainNavigation(),
          );
        },
      ),
    );
  }
}

/// Shown while saved data loads.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.primaryGreen,
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'AgriVision NTB',
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 20),
          TenunBand(height: 22),
          SizedBox(height: 28),
          SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
