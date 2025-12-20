import 'dart:async';
import 'package:flutter/material.dart';
import 'package:location/location.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class CitizenSensorScreen extends StatefulWidget {
  const CitizenSensorScreen({super.key});

  @override
  State<CitizenSensorScreen> createState() => _CitizenSensorScreenState();
}

class _CitizenSensorScreenState extends State<CitizenSensorScreen> {
  bool scanning = false;
  String status = "Capteurs inactifs";
  StreamSubscription? _scanSubscription;
  Timer? _periodicLocationTimer;

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  @override
  void initState() {
    super.initState();
    FlutterBluePlus.setLogLevel(LogLevel.verbose);
    _initLocalNotifications();
    _startPeriodicLocationUpdate();
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    _periodicLocationTimer?.cancel();
    super.dispose();
  }

  /// 🔹 Initialisation notifications locales
  Future<void> _initLocalNotifications() async {
    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initSettings =
        InitializationSettings(android: androidInit);
    await flutterLocalNotificationsPlugin.initialize(initSettings);
  }

  /// 🔹 Vérification des permissions GPS
  Future<bool> _checkPermissions() async {
    Location location = Location();

    bool serviceEnabled = await location.serviceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await location.requestService();
      if (!serviceEnabled) return false;
    }

    PermissionStatus permissionGranted = await location.hasPermission();
    if (permissionGranted == PermissionStatus.denied) {
      permissionGranted = await location.requestPermission();
      if (permissionGranted != PermissionStatus.granted) return false;
    }

    return true;
  }

  /// 🔹 Mise à jour de la position utilisateur dans Firestore
  Future<void> _updateUserLocation() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final location = Location();
      final loc = await location.getLocation();

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
        'lastLocation': GeoPoint(loc.latitude!, loc.longitude!),
        'lastLocationUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      print("Erreur mise à jour localisation: $e");
    }
  }

  /// 🔹 Scan BLE + vérification motos volées
  Future<void> startBleScan() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    bool currentlyScanning = await FlutterBluePlus.isScanning.first;
    if (currentlyScanning) await FlutterBluePlus.stopScan();

    await FlutterBluePlus.startScan(
      timeout: const Duration(seconds: 5),
      androidScanMode: AndroidScanMode.lowLatency,
    );

    _scanSubscription = FlutterBluePlus.scanResults.listen((results) async {
      for (ScanResult r in results) {
        final String deviceId = r.device.remoteId.str;

        try {
          final query = await FirebaseFirestore.instance
              .collection('motos')
              .where('deviceId', isEqualTo: deviceId)
              .where('status', isEqualTo: 'volée')
              .get();

          if (query.docs.isNotEmpty) {
            final moto = query.docs.first.data();

            final loc = await Location().getLocation();

            // 🔹 Enregistrer la détection
            await FirebaseFirestore.instance.collection('detections').add({
              'scannerId': user.uid,
              'deviceId': deviceId,
              'motoId': query.docs.first.id,
              'timestamp': FieldValue.serverTimestamp(),
              'rssi': r.rssi,
              'lat': loc.latitude,
              'lng': loc.longitude,
            });

            // 🔹 Notification locale
            if (mounted) {
              await flutterLocalNotificationsPlugin.show(
                moto['immatriculation'].hashCode,
                "⚠️ Moto volée détectée",
                "Moto ${moto['immatriculation']} repérée près de vous",
                const NotificationDetails(
                  android: AndroidNotificationDetails(
                    'ble_detection_channel',
                    'Détections BLE',
                    importance: Importance.max,
                    priority: Priority.high,
                  ),
                ),
              );
            }

            // ⚡ Les Cloud Functions se chargeront de la notification globale ou par zone
          }
        } catch (e) {
          print("Erreur Firestore BLE: $e");
        }
      }
    });
  }

  /// 🔹 GPS simple (enregistrement de la position)
  Future<void> startGps() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final location = Location();
      final locData = await location.getLocation();

      await FirebaseFirestore.instance.collection('sensor_data').add({
        'userId': user.uid,
        'lat': locData.latitude,
        'lng': locData.longitude,
        'timestamp': FieldValue.serverTimestamp(),
        'type': 'gps',
      });

      // 🔹 Mettre à jour la dernière position Firestore
      await _updateUserLocation();
    } catch (e) {
      print("Erreur Firestore GPS: $e");
    }
  }

  /// 🔹 Démarrage des capteurs
  Future<void> _startSensors() async {
    setState(() {
      scanning = true;
      status = "Activation des capteurs...";
    });

    bool ok = await _checkPermissions();
    if (!ok) {
      setState(() {
        scanning = false;
        status = "Permissions refusées";
      });
      return;
    }

    await startGps();
    await startBleScan();

    if (mounted) {
      setState(() {
        scanning = false;
        status = "Scan terminé (GPS + BLE)";
      });
    }
  }

  /// 🔹 Mise à jour périodique de la position (optimisation batterie)
  void _startPeriodicLocationUpdate() {
    _periodicLocationTimer =
        Timer.periodic(const Duration(minutes: 15), (_) => _updateUserLocation());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Capteurs GPS & BLE")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(status, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: scanning ? null : _startSensors,
              icon: const Icon(Icons.sensors),
              label: const Text("Activer les capteurs"),
            ),
          ],
        ),
      ),
    );
  }
}
