// ignore_for_file: invalid_use_of_visible_for_testing_member

// Draws the README pictures from the real screens with sample data.
//
//   flutter test tool/screenshots_test.dart
//
// The files go to screenshots/, or to the folder in the OUT variable. DARK=1
// draws every screen in dark mode. The map
// loads OpenStreetMap tiles, so that one needs a connection.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:agrivision_ntb/config/app_theme.dart';
import 'package:agrivision_ntb/models/disease.dart';
import 'package:agrivision_ntb/models/pesticide.dart';
import 'package:agrivision_ntb/models/plant.dart';
import 'package:agrivision_ntb/models/scan_result.dart';
import 'package:agrivision_ntb/models/treatment_schedule.dart';
import 'package:agrivision_ntb/models/user.dart';
import 'package:agrivision_ntb/providers/app_provider.dart';
import 'package:agrivision_ntb/providers/field_provider.dart';
import 'package:agrivision_ntb/screens/auth/onboarding_screen.dart';
import 'package:agrivision_ntb/screens/calculator/calculator_screen.dart';
import 'package:agrivision_ntb/screens/consultation/consultation_screen.dart';
import 'package:agrivision_ntb/screens/encyclopedia/disease_detail_screen.dart';
import 'package:agrivision_ntb/screens/encyclopedia/encyclopedia_screen.dart';
import 'package:agrivision_ntb/screens/farm/farm_management_screen.dart';
import 'package:agrivision_ntb/screens/main_navigation.dart';
import 'package:agrivision_ntb/screens/pesticide/pesticide_detail_screen.dart';
import 'package:agrivision_ntb/screens/pesticide/pesticide_finder_screen.dart';
import 'package:agrivision_ntb/screens/plant_guide/plant_detail_screen.dart';
import 'package:agrivision_ntb/screens/plant_guide/plant_guide_screen.dart';
import 'package:agrivision_ntb/screens/prediction/prediction_alert_screen.dart';
import 'package:agrivision_ntb/screens/scan/scan_result_screen.dart';
import 'package:agrivision_ntb/screens/search/search_screen.dart';
import 'package:agrivision_ntb/screens/weather/weather_dashboard_screen.dart';
import 'package:agrivision_ntb/services/outbreak_service.dart';
import 'package:agrivision_ntb/services/weather_service.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/helpers.dart';

final _out = Platform.environment['OUT'] ?? 'screenshots';
final _allDark = Platform.environment['DARK'] == '1';
final _frame = GlobalKey();

/// Three sample days in the format BMKG uses.
Map<String, dynamic> _forecast() {
  final now = DateTime.now().toUtc();
  const hours = [
    (0, 27, 86, 'Cerah Berawan'),
    (3, 30, 78, 'Cerah Berawan'),
    (6, 31, 74, 'Hujan Ringan'),
    (9, 29, 82, 'Hujan Ringan'),
    (12, 26, 90, 'Berawan'),
  ];
  return {
    'data': [
      {
        'cuaca': [
          for (var day = 0; day < 3; day++)
            [
              for (final (hour, t, hu, text) in hours)
                {
                  'datetime': DateTime.utc(
                    now.year,
                    now.month,
                    now.day + day,
                    hour,
                  ).toIso8601String(),
                  't': t - day,
                  'hu': hu,
                  'ws': 11,
                  'tcc': 60,
                  'weather_desc': day == 1 ? 'Cerah Berawan' : text,
                },
            ],
        ],
      },
    ],
  };
}

ScanResult _scan(int n, String? disease, String plant, double severity) =>
    scanResult(
      id: 'scan-000$n',
      plantType: plant,
      diseaseId: disease,
      status: disease == null
          ? DiagnosisStatus.healthy
          : DiagnosisStatus.diseased,
      severity: severity,
      latitude: -8.70 + n * 0.055,
      longitude: 116.20 + n * 0.09,
      date: DateTime.now().subtract(Duration(days: n, hours: n)),
    );

TreatmentSchedule _job(
  String id,
  String name,
  String type,
  String dosage,
  int days,
) => TreatmentSchedule(
  id: id,
  scanResultId: '',
  treatmentName: name,
  treatmentType: type,
  description: '',
  dosage: dosage,
  scheduledDate: DateUtils.dateOnly(
    DateTime.now(),
  ).add(Duration(days: days, hours: 23, minutes: 30)),
  recurrence: days == 0 ? RecurrenceType.weekly : RecurrenceType.none,
);

Future<void> _loadIcons() async {
  final file = File(
    '${Platform.environment['FLUTTER_ROOT']}'
    '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  final bytes = await file.readAsBytes();
  final loader = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(bytes)));
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  useTestDatabase();
  setUpAll(() async {
    await loadRoboto();
    await _loadIcons();
  });

  late AppProvider app;
  late FieldProvider field;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    ignoreNotifications();
    debugDisableShadows = false;
    await initializeDateFormatting('id');
    await EasyLocalization.ensureInitialized();
    app = AppProvider();
    field = FieldProvider(
      weather: WeatherService(
        httpClient: MockClient((_) async => jsonResponse(_forecast())),
      ),
      outbreaks: OutbreakService(
        // No community server, so the map shows the farmer's own scans.
        api: fakeApi((_) async => jsonResponse({}, 503)),
      ),
    );
  });

  void shot(
    String name,
    Widget Function() screen, {
    String? tab,
    double scroll = 0,
    bool dark = false,
  }) {
    testWidgets(name, (tester) async {
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.devicePixelRatio = 2;
      tester.view.padding = const FakeViewPadding(top: 60, bottom: 30);
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        await app.setUser(
          User(
            id: 'u1',
            name: 'Petani NTB',
            phone: '',
            village: '',
            district: 'Praya',
            regency: 'Lombok Tengah',
            farmTypes: const ['Padi', 'Cabai'],
            registeredAt: DateTime(2026),
          ),
        );
        for (final scan in [
          _scan(5, null, 'Padi', 0),
          _scan(4, 'corn_downy_mildew', 'Jagung', 28),
          _scan(3, null, 'Cabai', 0),
          _scan(2, 'chili_anthracnose', 'Cabai', 34),
          _scan(1, 'rice_blast', 'Padi', 22),
        ]) {
          await app.addScanResult(scan);
        }
        await app.addTreatmentSchedule(
          _job('a', 'Periksa gejala blas', 'organik', 'Seluruh petak', 0),
        );
        await app.addTreatmentSchedule(
          _job('b', 'Semprot Dithane M-45', 'fungisida', '2 gram per liter', 3),
        );
        await field.initialize(app.currentUser);
        await tester.pumpWidget(
          RepaintBoundary(
            key: _frame,
            child: EasyLocalization(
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
                    debugShowCheckedModeBanner: false,
                    localizationsDelegates: context.localizationDelegates,
                    supportedLocales: context.supportedLocales,
                    locale: context.locale,
                    theme: dark || _allDark
                        ? AppTheme.darkTheme
                        : AppTheme.lightTheme,
                    home: screen(),
                  ),
                ),
              ),
            ),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      Future<void> settle(int frames) async {
        for (var i = 0; i < frames; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await settle(25);
      if (tab != null) {
        await tester.tap(find.byIcon(_tabs[tab]!).last);
        await settle(10);
        if (tab == 'map') {
          for (var i = 0; i < 40; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 120)),
            );
            await settle(3);
          }
        }
      }
      if (scroll > 0) {
        await tester.drag(
          find.byType(Scrollable).first,
          Offset(0, -scroll),
          warnIfMissed: false,
        );
        await settle(12);
      }
      await tester.runAsync(() async {
        final box =
            _frame.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await box.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        await Directory(_out).create(recursive: true);
        await File('$_out/$name.png').writeAsBytes(data!.buffer.asUint8List());
      });
      tester.takeException();
      debugDisableShadows = true;
    });
  }

  shot('home_screen', () => const MainNavigation());
  shot('home_more', () => const MainNavigation(), scroll: 700);
  shot('history_screen', () => const MainNavigation(), tab: 'history');
  shot('outbreak_map', () => const MainNavigation(), tab: 'map');
  shot('calendar_screen', () => const MainNavigation(), tab: 'calendar');
  shot('profile_screen', () => const MainNavigation(), tab: 'profile');
  shot('weather_screen', () => const WeatherDashboardScreen());
  shot('weather_more', () => const WeatherDashboardScreen(), scroll: 620);
  shot(
    'scan_result',
    () => ScanResultScreen(scanResult: app.scanResults.first),
  );
  shot(
    'scan_result_more',
    () => ScanResultScreen(scanResult: app.scanResults.first),
    scroll: 600,
  );
  shot('encyclopedia', () => const EncyclopediaScreen());
  shot(
    'disease_detail',
    () => DiseaseDetailScreen(disease: Disease.getById('rice_blast')!),
  );
  shot('pesticides', () => const PesticideFinderScreen());
  shot(
    'pesticide_detail',
    () => PesticideDetailScreen(pesticide: Pesticide.pesticidesNTB.first),
  );
  shot('plants', () => const PlantGuideScreen());
  shot('plant_detail', () => PlantDetailScreen(plant: Plant.ntbPlants.first));
  shot('prediction', () => const PredictionAlertScreen());
  shot('farms', () => const FarmManagementScreen());
  shot('consultation', () => const ConsultationScreen());
  shot('calculator', () => const CalculatorScreen());
  shot('search', () => const SearchScreen());
  shot('onboarding', () => const OnboardingScreen());
  shot('home_dark', () => const MainNavigation(), dark: true);
}

const _tabs = {
  'history': Icons.history,
  'map': Icons.map_outlined,
  'calendar': Icons.calendar_month_outlined,
  'profile': Icons.person_outline,
};
