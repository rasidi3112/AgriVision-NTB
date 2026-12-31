import 'package:agrivision_ntb/config/app_theme.dart';
import 'package:agrivision_ntb/models/disease.dart';
import 'package:agrivision_ntb/models/pesticide.dart';
import 'package:agrivision_ntb/models/scan_result.dart';
import 'package:agrivision_ntb/models/user.dart';
import 'package:agrivision_ntb/providers/app_provider.dart';
import 'package:agrivision_ntb/providers/field_provider.dart';
import 'package:agrivision_ntb/screens/calculator/calculator_screen.dart';
import 'package:agrivision_ntb/screens/calendar/calendar_screen.dart';
import 'package:agrivision_ntb/screens/consultation/consultation_screen.dart';
import 'package:agrivision_ntb/screens/encyclopedia/disease_detail_screen.dart';
import 'package:agrivision_ntb/screens/encyclopedia/encyclopedia_screen.dart';
import 'package:agrivision_ntb/screens/farm/farm_management_screen.dart';
import 'package:agrivision_ntb/screens/history/history_screen.dart';
import 'package:agrivision_ntb/screens/home/home_screen.dart';
import 'package:agrivision_ntb/screens/map/outbreak_map_screen.dart';
import 'package:agrivision_ntb/screens/pesticide/pesticide_detail_screen.dart';
import 'package:agrivision_ntb/screens/prediction/prediction_alert_screen.dart';
import 'package:agrivision_ntb/screens/profile/profile_screen.dart';
import 'package:agrivision_ntb/screens/scan/scan_result_screen.dart';
import 'package:agrivision_ntb/screens/search/search_screen.dart';
import 'package:agrivision_ntb/screens/weather/weather_dashboard_screen.dart';
import 'package:agrivision_ntb/services/outbreak_service.dart';
import 'package:agrivision_ntb/services/weather_service.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// A BMKG answer for today and the next two days, with rain every afternoon.
Map<String, dynamic> forecastBody() {
  final now = DateTime.now().toUtc();
  return {
    'data': [
      {
        'cuaca': [
          for (var day = 0; day < 3; day++)
            [
              for (final (hour, text) in [(0, 'Berawan'), (6, 'Hujan Ringan')])
                {
                  'datetime': DateTime.utc(
                    now.year,
                    now.month,
                    now.day + day,
                    hour,
                  ).toIso8601String(),
                  't': 27,
                  'hu': 88,
                  'ws': 9,
                  'tcc': 80,
                  'weather_desc': text,
                },
            ],
        ],
      },
    ],
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useTestDatabase();
  setUpAll(loadRoboto);

  late AppProvider app;
  late FieldProvider field;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    ignoreNotifications();
    await initializeDateFormatting('id');
    await EasyLocalization.ensureInitialized();
    app = AppProvider();
    field = FieldProvider(
      weather: WeatherService(
        httpClient: MockClient((_) async => jsonResponse(forecastBody())),
      ),
      outbreaks: OutbreakService(
        api: fakeApi((_) async => jsonResponse({'outbreaks': []})),
      ),
    );
  });

  /// Shows [screen] on a small phone. Any overflow or build error fails.
  Future<void> show(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(360 * 2, 740 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await app.setUser(
        User(
          id: 'u1',
          name: 'Amaq Sahrul',
          phone: '',
          village: '',
          district: 'Praya',
          regency: 'Lombok Tengah',
          farmTypes: const ['Padi'],
          registeredAt: DateTime(2026),
        ),
      );
      await field.initialize(app.currentUser);
      await tester.pumpWidget(
        EasyLocalization(
          supportedLocales: const [Locale('id')],
          path: 'assets/translations',
          fallbackLocale: const Locale('id'),
          startLocale: const Locale('id'),
          child: MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: app),
              ChangeNotifierProvider.value(value: field),
            ],
            child: Builder(
              builder: (context) => MaterialApp(
                localizationsDelegates: context.localizationDelegates,
                supportedLocales: context.supportedLocales,
                locale: context.locale,
                theme: AppTheme.lightTheme,
                // Many phones are set to slightly larger text.
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(1.1)),
                  child: child!,
                ),
                home: screen,
              ),
            ),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('home shows alerts for the farmer\'s own district', (
    tester,
  ) async {
    await show(tester, const HomeScreen());
    expect(find.text('Amaq Sahrul'), findsOneWidget);
    expect(find.text('Peringatan Lahan · Praya'), findsOneWidget);
  });

  testWidgets('weather screen shows the forecast', (tester) async {
    await show(tester, const WeatherDashboardScreen());
    expect(find.text('Lombok Tengah'), findsOneWidget);
    expect(find.text('Kec. Praya'), findsOneWidget);
    expect(find.text('27°'), findsWidgets);
  });

  testWidgets('prediction screen shows the matching risk', (tester) async {
    await show(tester, const PredictionAlertScreen());
    expect(find.text('Blas Padi'), findsOneWidget);
  });

  testWidgets('a pending scan is never called healthy', (tester) async {
    await show(
      tester,
      ScanResultScreen(
        scanResult: scanResult(
          status: DiagnosisStatus.pending,
          diseaseId: null,
        ),
      ),
    );
    expect(find.text('Menunggu Diagnosis'), findsOneWidget);
    expect(find.text('Tanaman Sehat'), findsNothing);
    expect(find.text('Selamat!'), findsNothing);
  });

  testWidgets('search finds diseases, crops and products', (tester) async {
    await show(tester, const SearchScreen());
    await tester.enterText(find.byType(TextField), 'blas');
    await tester.pump();
    expect(find.text('Blas Padi'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'mankozeb');
    await tester.pump();
    expect(find.text('Dithane M-45'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pump();
    expect(find.textContaining('Tidak ada hasil'), findsOneWidget);
  });

  testWidgets('calculator accepts a decimal comma', (tester) async {
    await show(tester, const CalculatorScreen());
    await tester.enterText(find.byType(TextField).first, '0,5');
    await tester.pump();
    expect(find.text('100-125 kg'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '0');
    await tester.pump();
    expect(find.textContaining('di atas nol'), findsOneWidget);
  });

  testWidgets('consultation without a server answers from the phone', (
    tester,
  ) async {
    await show(tester, const ConsultationScreen());
    await tester.enterText(
      find.byType(TextField),
      'Bagaimana mengatasi blas padi?',
    );
    await tester.testTextInput.receiveAction(TextInputAction.send);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('Isi API key Groq'), findsOneWidget);
    expect(find.textContaining('Pyricularia'), findsOneWidget);
  });

  final others = <String, Widget Function()>{
    'calendar': () => const CalendarScreen(),
    'history': () => const HistoryScreen(),
    'map': () => const OutbreakMapScreen(),
    'farm': () => const FarmManagementScreen(),
    'profile': () => const ProfileScreen(),
    'encyclopedia': () => const EncyclopediaScreen(),
    'disease detail': () =>
        DiseaseDetailScreen(disease: Disease.getById('rice_blast')!),
    'pesticide detail': () =>
        PesticideDetailScreen(pesticide: Pesticide.getById('score')!),
    'scan result': () => ScanResultScreen(scanResult: scanResult()),
  };
  for (final entry in others.entries) {
    testWidgets('${entry.key} opens on a small phone', (tester) async {
      await show(tester, entry.value());
      expect(find.byType(Scaffold), findsWidgets);
    });
  }
}
