import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';

import '../citizen/citizen_home_screen.dart';
import '../citizen/citizen_help_screen.dart';
import '../police/police_dashboard_screen.dart';

class OnboardingScreen extends StatefulWidget {
  @override
  _OnboardingScreenState createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _selectedIndex = 0;
  String? _userRole;
  bool _isCheckingAuth = true;
  
  StreamSubscription<User?>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _initAuthListener();
  }

  void _initAuthListener() {
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user != null) {
        try {
          final doc = await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();
          
          if (mounted) {
            setState(() {
              _userRole = doc.data()?['role'];
              _isCheckingAuth = false;
            });
          }
        } catch (e) {
          print("Erreur lors de la récupération du rôle: $e");
          if (mounted) {
            setState(() => _isCheckingAuth = false);
          }
        }
      } else {
        if (mounted) {
          setState(() {
            _userRole = null;
            _selectedIndex = 0;
            _isCheckingAuth = false;
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  List<Widget> _getScreens(User? user) {
    if (_isCheckingAuth) {
      return [
        const Center(child: CircularProgressIndicator()),
        const SizedBox.shrink(),
      ];
    }
    
    if (user == null) {
      return [
        _buildGuestHomeScreen(),
        const CitizenHelpScreen(),
      ];
    }
    
    if (_userRole == "police") {
      return [
        const PoliceDashboardScreen(),
        const CitizenHelpScreen(),
      ];
    }
    
    return [
      const CitizenHomeScreen(),
      const CitizenHelpScreen(),
    ];
  }

  Widget _buildGuestHomeScreen() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1A2A3D), Color(0xFF0F1E33)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icône
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.security,
                  size: 80,
                  color: Colors.lightBlueAccent,
                ),
              ),
              const SizedBox(height: 32),
              
              // Titre
              const Text(
                "Bienvenue sur Signalement de Vol",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              
              // Description
              const Text(
                "Protégez votre communauté contre les vols de motos\n"
                "Signalez, partagez et restez informé",
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white70,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              
              // Bouton Connexion
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pushNamed(context, '/login'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    "Se connecter",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Bouton Créer un compte
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pushNamed(context, '/register'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    "Créer un compte",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              
              // Lien vers signalements publics
              TextButton(
                onPressed: () => Navigator.pushNamed(context, '/publicFeed'),
                child: const Text(
                  "Voir les signalements publics",
                  style: TextStyle(
                    color: Colors.lightBlueAccent,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<BottomNavigationBarItem> _getNavItems(User? user) {
    if (_isCheckingAuth) {
      return [
        const BottomNavigationBarItem(
          icon: Icon(Icons.home),
          label: "Accueil",
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.help),
          label: "Aide",
        ),
      ];
    }
    
    final items = [
      const BottomNavigationBarItem(
        icon: Icon(Icons.home),
        label: "Accueil",
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.help_outline),
        label: "Conseils",
      ),
    ];

    if (user != null && _userRole == "police") {
      items.insert(
        0,
        const BottomNavigationBarItem(
          icon: Icon(Icons.dashboard),
          label: "Dashboard",
        ),
      );
    }
    
    return items;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text(
          "Signalement de Vol",
          style: TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          if (FirebaseAuth.instance.currentUser != null)
            IconButton(
              icon: const Icon(Icons.share),
              tooltip: "Partager l'application",
              onPressed: () {
                Share.share(
                  "🔐 Signalement de Vol - Protégez votre communauté !\n\n"
                  "Signalez les vols de motos, recevez des alertes en temps réel\n"
                  "et contribuez à la sécurité de votre quartier.\n\n"
                  "Téléchargez l'application dès maintenant !",
                  subject: "Signalement de Vol",
                );
              },
            ),
        ],
      ),
      drawer: _buildDrawer(),
      body: IndexedStack(
        index: _selectedIndex,
        children: _getScreens(FirebaseAuth.instance.currentUser),
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        onTap: (index) {
          final items = _getNavItems(FirebaseAuth.instance.currentUser);
          if (index < items.length) {
            setState(() {
              _selectedIndex = index;
            });
          }
        },
        items: _getNavItems(FirebaseAuth.instance.currentUser),
      ),
    );
  }

  Widget _buildDrawer() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return _buildGuestDrawer();
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildErrorDrawer(snapshot.error.toString());
        }

        if (!snapshot.hasData) {
          return const Drawer(
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};
        final prenom = data['prenom'] ?? "";
        final nom = data['nom'] ?? "";
        final role = data['role'] ?? "citizen";
        final initial = prenom.isNotEmpty
            ? prenom[0].toUpperCase()
            : (nom.isNotEmpty ? nom[0].toUpperCase() : "?");

        return Drawer(
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1A2A3D), Color(0xFF0F1E33)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                UserAccountsDrawerHeader(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.blueAccent, Colors.lightBlueAccent],
                    ),
                  ),
                  accountName: Text(
                    "$prenom $nom",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  accountEmail: Text(
                    user.email ?? "Utilisateur",
                    style: const TextStyle(fontSize: 14),
                  ),
                  currentAccountPicture: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: CircleAvatar(
                      backgroundColor: Colors.white,
                      child: Text(
                        initial,
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.blueAccent,
                        ),
                      ),
                    ),
                  ),
                ),
                _buildDrawerItem(
                  icon: Icons.public,
                  label: "Signalements publics",
                  onTap: () => Navigator.pushNamed(context, '/publicFeed'),
                ),
                _buildDrawerItem(
                  icon: Icons.person,
                  label: "Mon profil",
                  onTap: () => Navigator.pushNamed(context, '/editProfile'),
                ),
                _buildDrawerItem(
                  icon: Icons.motorcycle,
                  label: "Mes motos",
                  onTap: () => Navigator.pushNamed(context, '/myMotos'),
                ),
                _buildDrawerItem(
                  icon: Icons.add_circle,
                  label: "Ajouter une moto",
                  onTap: () => Navigator.pushNamed(context, '/addMoto'),
                ),
                _buildDrawerItem(
                  icon: Icons.report,
                  label: "Mes signalements",
                  onTap: () => Navigator.pushNamed(context, '/myReports'),
                ),
                const Divider(color: Colors.white24),
                _buildDrawerItem(
                  icon: Icons.qr_code,
                  label: "Mon QR code",
                  onTap: () => Navigator.pushNamed(context, '/userQr'),
                ),
                if (role == "citizen")
                  _buildDrawerItem(
                    icon: Icons.qr_code_scanner,
                    label: "Scanner un QR",
                    onTap: () => Navigator.pushNamed(context, '/citizenQr'),
                  ),
                if (role == "citizen")
                  _buildDrawerItem(
                    icon: Icons.sensors,
                    label: "Activer les capteurs",
                    onTap: () => Navigator.pushNamed(context, '/citizenSensor'),
                  ),
                const Divider(color: Colors.white24),
                _buildDrawerItem(
                  icon: Icons.logout,
                  label: "Déconnexion",
                  color: Colors.redAccent,
                  onTap: _logout,
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    "Version 1.0.0",
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white38,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGuestDrawer() {
    return Drawer(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1A2A3D), Color(0xFF0F1E33)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.blueAccent, Colors.lightBlueAccent],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.security, size: 48, color: Colors.white),
                  SizedBox(height: 8),
                  Text(
                    "Invité",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    "Connectez-vous pour accéder à toutes les fonctionnalités",
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            _buildDrawerItem(
              icon: Icons.public,
              label: "Signalements publics",
              onTap: () => Navigator.pushNamed(context, '/publicFeed'),
            ),
            const Divider(color: Colors.white24),
            _buildDrawerItem(
              icon: Icons.login,
              label: "Se connecter",
              color: Colors.lightBlueAccent,
              onTap: () => Navigator.pushNamed(context, '/login'),
            ),
            _buildDrawerItem(
              icon: Icons.app_registration,
              label: "Créer un compte",
              color: Colors.lightBlueAccent,
              onTap: () => Navigator.pushNamed(context, '/register'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    return ListTile(
      leading: Icon(icon, color: color ?? Colors.white70),
      title: Text(
        label,
        style: TextStyle(
          color: color ?? Colors.white,
          fontWeight: color != null ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      onTap: onTap,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      hoverColor: Colors.white.withOpacity(0.1),
    );
  }

  Widget _buildErrorDrawer(String error) {
    return Drawer(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              const Text(
                "Erreur de chargement",
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
              const SizedBox(height: 8),
              Text(
                error,
                style: const TextStyle(color: Colors.white54, fontSize: 12),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  Navigator.pushReplacementNamed(context, '/');
                },
                child: const Text("Réessayer"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Déconnexion"),
        content: const Text("Voulez-vous vraiment vous déconnecter ?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Annuler"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Se déconnecter"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Déconnexion réussie"),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pushReplacementNamed(context, '/');
      }
    }
  }
}