import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:qr_flutter/qr_flutter.dart';


class CitizenHomeScreen extends StatefulWidget {
  const CitizenHomeScreen({super.key});

  @override
  State<CitizenHomeScreen> createState() => _CitizenHomeScreenState();
}

class _CitizenHomeScreenState extends State<CitizenHomeScreen> {
  int motoCount = 0;
  int reportCount = 0;
  int pendingCount = 0;
  int validatedCount = 0;
  String qrCodeData = "";

  @override
  void initState() {
    super.initState();
    _loadStats();
    _loadQrCode();
  }

  Future<void> _loadStats() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final uid = user.uid;

    final motos = await FirebaseFirestore.instance
        .collection('motos')
        .where('userId', isEqualTo: uid)
        .get();

    final reports = await FirebaseFirestore.instance
        .collection('reports')
        .where('userId', isEqualTo: uid)
        .get();

    int pending = 0;
    int validated = 0;

    for (var d in reports.docs) {
      final data = d.data();
      if (data['isValidated'] == true) {
        validated++;
      } else {
        pending++;
      }
    }

    setState(() {
      motoCount = motos.docs.length;
      reportCount = reports.docs.length;
      pendingCount = pending;
      validatedCount = validated;
    });
  }

  Future<void> _loadQrCode() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    if (doc.exists) {
      final data = doc.data();
      setState(() {
        qrCodeData = data?['qrCodeData'] ?? "";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final double width = constraints.maxWidth;

          final int columns = width >= 900 ? 4 : (width >= 600 ? 3 : 2);
          final double horizontalPadding = width < 360 ? 12 : 16;
          final double gap = width < 360 ? 10 : 12;
          final double cardPadding = width < 360 ? 12 : 16;
          final double cardWidth =
              (width - horizontalPadding * 2 - gap * (columns - 1)) / columns;

          final double statNumberFont = width < 360
              ? 18
              : (width < 600 ? 20 : 22);
          final double statLabelFont = width < 360 ? 12 : 14;
          final double iconSize = width < 360 ? 28 : 32;

          final double actionPadding = width < 360 ? 14 : 18;
          final double actionIconSize = width < 360 ? 26 : 32;
          final double actionTitleFont = width < 360 ? 16 : 18;

          return SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: Column(
                children: [
                  const SizedBox(height: 20),

                  // ✅ Affichage du QR code citoyen
                  if (qrCodeData.isNotEmpty)
                    Column(
                      children: [
                        Text(
                          "Mon QR Code",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        QrImageView(
                          data: qrCodeData,
                          version: QrVersions.auto,
                          size: 180.0,
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),

                  // ✅ Dashboard
                  Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      _statCard(
                        Icons.motorcycle,
                        "Motos",
                        motoCount,
                        cardWidth,
                        cardPadding,
                        iconSize,
                        statNumberFont,
                        statLabelFont,
                      ),
                      _statCard(
                        Icons.report,
                        "Signalements",
                        reportCount,
                        cardWidth,
                        cardPadding,
                        iconSize,
                        statNumberFont,
                        statLabelFont,
                      ),
                      _statCard(
                        Icons.timelapse,
                        "En attente",
                        pendingCount,
                        cardWidth,
                        cardPadding,
                        iconSize,
                        statNumberFont,
                        statLabelFont,
                      ),
                      _statCard(
                        Icons.check_circle,
                        "Validés",
                        validatedCount,
                        cardWidth,
                        cardPadding,
                        iconSize,
                        statNumberFont,
                        statLabelFont,
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // ✅ Actions
                  _menuButton(
                    Icons.qr_code_scanner,
                    "Scanner un QR Code",
                    '/citizenQr',
                    actionPadding,
                    actionIconSize,
                    actionTitleFont,
                  ),
                  const SizedBox(height: 15),
                  _menuButton(
                    Icons.gps_fixed,
                    "Activer GPS/BLE",
                    '/citizenSensor',
                    actionPadding,
                    actionIconSize,
                    actionTitleFont,
                  ),
                  const SizedBox(height: 15),
                  _menuButton(
                    Icons.report,
                    "Déclarer un vol",
                    '/createReport',
                    actionPadding,
                    actionIconSize,
                    actionTitleFont,
                  ),
                  const SizedBox(height: 15),
                  _menuButton(
                    Icons.list_alt,
                    "Mes signalements",
                    '/myReports',
                    actionPadding,
                    actionIconSize,
                    actionTitleFont,
                  ),
                  const SizedBox(height: 15),
                  _menuButton(
                    Icons.motorcycle,
                    "Mes motos",
                    '/myMotos',
                    actionPadding,
                    actionIconSize,
                    actionTitleFont,
                  ),
                  const SizedBox(height: 15),
                  // 🔔 Nouveau bouton notifications
                  _menuButton(
                    Icons.notifications,
                    "Mes notifications",
                    '/notifications',
                    actionPadding,
                    actionIconSize,
                    actionTitleFont,
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _statCard(
    IconData icon,
    String label,
    int value,
    double width,
    double padding,
    double iconSize,
    double valueFont,
    double labelFont,
  ) {
    return SizedBox(
      width: width,
      child: Container(
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2A3D),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.blueAccent.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, size: iconSize, color: Colors.lightBlueAccent),
            const SizedBox(height: 10),
            Text(
              "$value",
              style: TextStyle(
                fontSize: valueFont,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Text(
              label,
              style: TextStyle(fontSize: labelFont, color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuButton(
    IconData icon,
    String title,
    String route,
    double padding,
    double iconSize,
    double titleFont,
  ) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, route),
      child: Container(
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2A3D),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.blueAccent.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, size: iconSize, color: Colors.lightBlueAccent),
            const SizedBox(width: 20),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: titleFont,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.lightBlueAccent),
          ],
        ),
      ),
    );
  }
}
