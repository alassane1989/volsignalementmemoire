import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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

  @override
  void initState() {
    super.initState();
    _loadStats();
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

  @override
  Widget build(BuildContext context) {
    // Pas d’AppBar ici → géré par OnboardingScreen
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final double width = constraints.maxWidth;

          // Breakpoints responsives
          final int columns = width >= 900 ? 4 : (width >= 600 ? 3 : 2);

          // Espacements et paddings adaptatifs
          final double horizontalPadding = width < 360 ? 12 : 16;
          final double gap = width < 360 ? 10 : 12;
          final double cardPadding = width < 360 ? 12 : 16;

          // Calcul de la largeur des cards dans un Wrap
          final double cardWidth =
              (width - horizontalPadding * 2 - gap * (columns - 1)) / columns;

          // Tailles de texte et icônes
          final double statNumberFont = width < 360 ? 18 : (width < 600 ? 20 : 22);
          final double statLabelFont = width < 360 ? 12 : 14;
          final double iconSize = width < 360 ? 28 : 32;

          // Boutons actions
          final double actionPadding = width < 360 ? 14 : 18;
          final double actionIconSize = width < 360 ? 26 : 32;
          final double actionTitleFont = width < 360 ? 16 : 18;

          return SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: Column(
                children: [
                  SizedBox(height: 20),
                  // Dashboard responsive
                  Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      _statCard(
                        icon: Icons.motorcycle,
                        label: "Motos",
                        value: motoCount,
                        width: cardWidth,
                        padding: cardPadding,
                        iconSize: iconSize,
                        valueFont: statNumberFont,
                        labelFont: statLabelFont,
                      ),
                      _statCard(
                        icon: Icons.report,
                        label: "Signalements",
                        value: reportCount,
                        width: cardWidth,
                        padding: cardPadding,
                        iconSize: iconSize,
                        valueFont: statNumberFont,
                        labelFont: statLabelFont,
                      ),
                      _statCard(
                        icon: Icons.timelapse,
                        label: "En attente",
                        value: pendingCount,
                        width: cardWidth,
                        padding: cardPadding,
                        iconSize: iconSize,
                        valueFont: statNumberFont,
                        labelFont: statLabelFont,
                      ),
                      _statCard(
                        icon: Icons.check_circle,
                        label: "Validés",
                        value: validatedCount,
                        width: cardWidth,
                        padding: cardPadding,
                        iconSize: iconSize,
                        valueFont: statNumberFont,
                        labelFont: statLabelFont,
                      ),
                    ],
                  ),
                  SizedBox(height: 20),
                  // Actions responsives
                  _menuButton(
                    icon: Icons.report,
                    title: "Déclarer un vol",
                    route: '/createReport',
                    padding: actionPadding,
                    iconSize: actionIconSize,
                    titleFont: actionTitleFont,
                  ),
                  SizedBox(height: 15),
                  _menuButton(
                    icon: Icons.list_alt,
                    title: "Mes signalements",
                    route: '/myReports',
                    padding: actionPadding,
                    iconSize: actionIconSize,
                    titleFont: actionTitleFont,
                  ),
                  SizedBox(height: 15),
                  _menuButton(
                    icon: Icons.motorcycle,
                    title: "Mes motos",
                    route: '/myMotos',
                    padding: actionPadding,
                    iconSize: actionIconSize,
                    titleFont: actionTitleFont,
                  ),
                  SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required String label,
    required int value,
    required double width,
    required double padding,
    required double iconSize,
    required double valueFont,
    required double labelFont,
  }) {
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
              style: TextStyle(
                fontSize: labelFont,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuButton({
    required IconData icon,
    required String title,
    required String route,
    required double padding,
    required double iconSize,
    required double titleFont,
  }) {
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
