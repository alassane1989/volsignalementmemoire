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
import 'screens/citizen/citizen_qr_screen.dart';
import 'screens/citizen/citizen_sensor_screen.dart';
import 'screens/citizen/user_qr_screen.dart';
import 'screens/citizen/moto_qr_screen.dart';
import 'screens/citizen/citizen_notification_screen.dart';

// Police
import 'screens/police/police_home_screen.dart';
import 'screens/police/police_login_screen.dart';
import 'screens/police/police_dashboard_screen.dart';
import 'screens/police/plate_check_screen.dart';
import 'screens/police/police_report_detail_screen.dart';
import 'screens/police/verify_plate_screen.dart';
import 'screens/police/verification_history_screen.dart';
import 'screens/police/scan_plate_screen.dart';

import 'notification_helper.dart';

import 'utils/date_formatter.dart';


final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

/// 🔥 BACKGROUND (APP FERMÉE)
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  debugPrint("Notification reçue en background: ${message.notification?.title}");
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

// ✅ Initialiser le formateur de dates
  await DateFormatter.initialize();
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  await Hive.initFlutter();
  await Hive.openBox('offline_reports');

  await initNotifications();

  runApp(FCMInitializer(child: MyApp()));
}

/// 🔔 INITIALISATION DES NOTIFICATIONS
Future<void> initNotifications() async {
  const AndroidInitializationSettings androidInit =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initSettings =
      InitializationSettings(android: androidInit);

  await flutterLocalNotificationsPlugin.initialize(initSettings);

  /// 🔐 Permissions Android 13+
  await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  /// 🔔 CHANNEL
  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'default_channel',
    'Alertes Moto',
    description: 'Alertes BLE et notifications par zone',
    importance: Importance.high,
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  /// 🔑 Récupération du token FCM
  final token = await FirebaseMessaging.instance.getToken();
  debugPrint("FCM Token: $token");

  /// 🔔 APP OUVERTE (foreground)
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
            'Alertes Moto',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
      );
    }
  });

  /// 🔔 TAP SUR NOTIF (background)
  FirebaseMessaging.onMessageOpenedApp.listen((message) {
    debugPrint("Notification ouverte par l’utilisateur: ${message.notification?.title}");
  });

  /// 🔔 APP FERMÉE (terminated)
  final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
  if (initialMessage != null) {
    debugPrint("Notification reçue au démarrage: ${initialMessage.notification?.title}");
  }
}

/// 🔁 TOKEN + ZONE
Future<void> updateFcmTokenAndZone(String zone) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;

  final token = await FirebaseMessaging.instance.getToken();
  if (token != null) {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .update({
      'fcmToken': token,
      'zone': zone,
    });
  }

  // 🔔 Abonnement aux topics
  await FirebaseMessaging.instance.subscribeToTopic("zone_$zone");
  await FirebaseMessaging.instance.subscribeToTopic("citizens");
  await FirebaseMessaging.instance.subscribeToTopic("police");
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
        '/citizenHome': (context) => CitizenHomeScreen(),
        '/adminSteps': (context) => AdminStepsScreen(),

        // Police
        '/policeHome': (context) => PoliceHomeScreen(),
        '/policeLogin': (context) => PoliceLoginScreen(),
        '/policeDashboard': (context) => PoliceDashboardScreen(),
        '/plateCheck': (context) => PlateCheckScreen(),
        '/policeReportDetail': (context) => const PoliceReportDetailScreen(),
        '/verifyPlate': (context) => VerifyPlateScreen(),
        '/verificationHistory': (context) => VerificationHistoryScreen(),
        '/scanPlate': (context) => ScanPlateScreen(),

        // Citizen extras
        '/notifications': (context) => CitizenNotificationsScreen(
              userId: FirebaseAuth.instance.currentUser?.uid ?? "all",
            ),
        '/citizenQr': (context) => const CitizenQrScreen(),
        '/citizenSensor': (context) => const CitizenSensorScreen(),
        '/userQr': (context) => const UserQrScreen(),
      },

      /// Moto QR avec argument
      onGenerateRoute: (settings) {
        if (settings.name == '/motoQr') {
          final motoId = settings.arguments as String;
          return MaterialPageRoute(
            builder: (context) => MotoQrScreen(motoId: motoId),
          );
        }
        return null;
      },

      theme: ThemeData.dark(),
    );
  }
}

/// 🔁 CONNECTIVITÉ + SYNC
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
    listenToConnectivity();
  }

  @override
  Widget build(BuildContext context) => widget.child;

  void listenToConnectivity() {
    Connectivity().onConnectivityChanged.listen((result) async {
      if (result != ConnectivityResult.none) {
        await _reportService.syncOfflineReports();
      }
    });
  }
}
