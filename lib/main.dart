import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

// Models & Services
import 'models/Report.dart';
import 'services/report_service.dart';

// Auth
import 'screens/auth/onboarding_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';

// Citizen
import 'screens/citizen/add_moto_screen.dart';
import 'screens/citizen/my_motos_screen.dart';
import 'screens/citizen/edit_profile_screen.dart';
import 'screens/citizen/create_report_screen.dart';
import 'screens/citizen/my_reports_screen.dart';
import 'screens/citizen/public_feed_screen.dart';
import 'screens/citizen/citizen_help_screen.dart';
import 'screens/citizen/citizen_home_screen.dart';
import 'screens/citizen/admin_steps_screen.dart';

// Police
import 'screens/police/police_home_screen.dart';
import 'screens/police/police_login_screen.dart';
import 'screens/police/police_dashboard_screen.dart';
import 'screens/police/plate_check_screen.dart';
import 'screens/police/police_report_detail_screen.dart';
import 'screens/police/verify_plate_screen.dart';
import 'screens/police/verification_history_screen.dart';
import 'screens/police/scan_plate_screen.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await Hive.initFlutter();
  await Hive.openBox('offline_reports');

  await initNotifications();

  runApp(FCMInitializer(child: MyApp()));
}

// 🔔 Initialisation des notifications
Future<void> initNotifications() async {
  const AndroidInitializationSettings androidInit =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initSettings = InitializationSettings(
    android: androidInit,
  );

  await flutterLocalNotificationsPlugin.initialize(initSettings);

  await FirebaseMessaging.instance.subscribeToTopic("citizens");

  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    final notification = message.notification;
    if (notification != null) {
      flutterLocalNotificationsPlugin.show(
        notification.hashCode,
        notification.title,
        notification.body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'default_channel',
            'Notifications',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
      );
    }
  });
}

// 🔁 Mise à jour du token FCM
Future<void> updateFcmToken() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;

  final token = await FirebaseMessaging.instance.getToken();
  if (token != null) {
    await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
      'fcmToken': token,
    });
  }
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      initialRoute: '/',
      routes: {
        '/': (context) => OnboardingScreen(),
        '/login': (context) => LoginScreen(),
        '/register': (context) => RegisterScreen(),
        '/editProfile': (context) => EditProfileScreen(),
        '/addMoto': (context) => AddMotoScreen(),
        '/myMotos': (context) => MyMotosScreen(),
        '/createReport': (context) => CreateReportScreen(),
        '/myReports': (context) => MyReportsScreen(),
        '/publicFeed': (context) => PublicFeedScreen(),
        '/citizenHelp': (context) => CitizenHelpScreen(),
         '/citizenHome': (context) => CitizenHomeScreen(), // ← AJOUTE CECI
        '/adminSteps': (context) => AdminStepsScreen(),
        '/policeHome': (context) => PoliceHomeScreen(),
        '/policeLogin': (context) => PoliceLoginScreen(),
        '/policeDashboard': (context) => PoliceDashboardScreen(),
        '/plateCheck': (context) => PlateCheckScreen(),
        '/policeReportDetail': (context) => const PoliceReportDetailScreen(),
        '/verifyPlate': (context) => VerifyPlateScreen(),
        '/verificationHistory': (context) => VerificationHistoryScreen(),
        '/scanPlate': (context) => ScanPlateScreen(),
      },
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: Color(0xFF0A1A2F),
        scaffoldBackgroundColor: Color(0xFF0F1E33),
        appBarTheme: AppBarTheme(
          backgroundColor: Color(0xFF0A1A2F),
          elevation: 0,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
          iconTheme: IconThemeData(color: Colors.white),
        ),
        textTheme: TextTheme(
          bodyLarge: TextStyle(color: Colors.white),
          bodyMedium: TextStyle(color: Colors.white70),
          titleLarge: TextStyle(color: Colors.white),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Color(0xFF1E3A5F),
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          labelStyle: TextStyle(color: Colors.white70),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Colors.white38),
            borderRadius: BorderRadius.circular(10),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Colors.lightBlueAccent),
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}

class FCMInitializer extends StatefulWidget {
  final Widget child;
  const FCMInitializer({required this.child});

  @override
  State<FCMInitializer> createState() => _FCMInitializerState();
}

class _FCMInitializerState extends State<FCMInitializer> {
  final ReportService _reportService = ReportService();

  @override
  void initState() {
    super.initState();
    updateFcmToken();
    listenToConnectivity();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }

  void listenToConnectivity() {
    Connectivity().onConnectivityChanged.listen((result) async {
      if (result != ConnectivityResult.none) {
        await _reportService.syncOfflineReports();
      }
    });
  }
}
