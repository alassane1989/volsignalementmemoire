import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserQrScreen extends StatelessWidget {
  const UserQrScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text("Mon QR Code")),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection("users").doc(user!.uid).get(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.data!.exists) {
            return const Center(child: Text("Utilisateur introuvable"));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final prenom = data["prenom"] ?? "";
          final nom = data["nom"] ?? "";

          // ✅ Génération du QR standardisé
          final qrCodeData = "https://signalement-vol.app/user/${user!.uid}";

          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                QrImageView(
                  data: qrCodeData,
                  version: QrVersions.auto,
                  size: 250.0,
                  backgroundColor: Colors.white,
                ),
                const SizedBox(height: 20),
                Text("Utilisateur : $prenom $nom", style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 20),
                const Text("QR Code généré automatiquement à l'inscription"),
              ],
            ),
          );
        },
      ),
    );
  }
}
