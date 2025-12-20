import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';

import '../citizen/citizen_home_screen.dart';
import '../citizen/citizen_help_screen.dart';

class OnboardingScreen extends StatefulWidget {
  @override
  _OnboardingScreenState createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _selectedIndex = 0;
  String? _userRole; // ✅ rôle de l’utilisateur

  @override
  void initState() {
    super.initState();
    FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user != null) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (doc.exists) {
          setState(() {
            _userRole = doc.data()?['role'];
          });
        }
      } else {
        setState(() {
          _userRole = null;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // ✅ Liste des écrans pour chaque onglet
    final List<Widget> _screens = [
      StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          final user = snapshot.data;
          if (user != null) {
            return CitizenHomeScreen();
          } else {
            return Center(child: Text("Veuillez vous connecter"));
          }
        },
      ),
      const CitizenHelpScreen(),
      if (_userRole == "police") Center(child: Text("Espace Police")), // ✅ conditionnel
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text("Signalement de Vol"),
        actions: [
          StreamBuilder<User?>(
            stream: FirebaseAuth.instance.authStateChanges(),
            builder: (context, snapshot) {
              final user = snapshot.data;
              if (user != null) {
                return IconButton(
                  icon: const Icon(Icons.share),
                  onPressed: () {
                    Share.share(
                      "Découvrez l'application Signalement de Vol \n"
                      "Signalez vos motos volées et protégez votre communauté !",
                      subject: "Application Signalement de Vol",
                    );
                  },
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),

      drawer: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.idTokenChanges(),
        builder: (context, authSnapshot) {
          final user = authSnapshot.data ?? FirebaseAuth.instance.currentUser;

          if (user == null) {
            // Drawer invité
            return Drawer(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  DrawerHeader(
                    decoration: const BoxDecoration(color: Colors.blue),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Icon(Icons.person, size: 64, color: Colors.white),
                        SizedBox(height: 8),
                        Text(
                          "Invité",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          "Veuillez vous connecter",
                          style: TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.public),
                    title: const Text("Signalements publics"),
                    onTap: () => Navigator.pushNamed(context, '/publicFeed'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.login),
                    title: const Text("Connexion"),
                    onTap: () => Navigator.pushNamed(context, '/login'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.app_registration),
                    title: const Text("Créer un compte"),
                    onTap: () => Navigator.pushNamed(context, '/register'),
                  ),
                ],
              ),
            );
          }

          // Drawer utilisateur connecté
          return StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Drawer(
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};
              final prenom = data['prenom'] ?? "";
              final nom = data['nom'] ?? "";
              final initial = prenom.isNotEmpty
                  ? prenom[0].toUpperCase()
                  : (nom.isNotEmpty ? nom[0].toUpperCase() : "?");

              return Drawer(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    UserAccountsDrawerHeader(
                      decoration: const BoxDecoration(color: Colors.blue),
                      accountName: Text(
                        initial,
                        style: const TextStyle(fontSize: 24),
                      ),
                      accountEmail: Text(user.email ?? "Utilisateur connecté"),
                      currentAccountPicture: CircleAvatar(
                        backgroundColor: Colors.white,
                        child: Text(
                          initial,
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.public),
                      title: const Text("Signalements publics"),
                      onTap: () => Navigator.pushNamed(context, '/publicFeed'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.person),
                      title: const Text("Mon profil"),
                      onTap: () => Navigator.pushNamed(context, '/editProfile'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.motorcycle),
                      title: const Text("Mes motos"),
                      onTap: () => Navigator.pushNamed(context, '/myMotos'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.add_circle),
                      title: const Text("Ajouter une moto"),
                      onTap: () => Navigator.pushNamed(context, '/addMoto'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.report),
                      title: const Text("Mes signalements"),
                      onTap: () => Navigator.pushNamed(context, '/myReports'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.qr_code),
                      title: const Text("Mon QR utilisateur"),
                      onTap: () => Navigator.pushNamed(context, '/userQr'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.qr_code_2),
                      title: const Text("QR de mes motos"),
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          '/motoQr',
                          arguments: "moto123",
                        );
                      },
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(
                        Icons.logout,
                        color: Colors.redAccent,
                      ),
                      title: const Text("Déconnexion"),
                      onTap: () async {
                        await FirebaseAuth.instance.signOut();
                        Navigator.pushReplacementNamed(context, '/login');
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),

      body: IndexedStack(index: _selectedIndex, children: _screens),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.person), label: "Citoyen"),
          const BottomNavigationBarItem(icon: Icon(Icons.info_outline), label: "Conseils"),
          if (_userRole == "police") // ✅ conditionnel
            const BottomNavigationBarItem(icon: Icon(Icons.shield), label: "Police"),
        ],
      ),
    );
  }
}
