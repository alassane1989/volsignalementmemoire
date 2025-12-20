import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MotoQrScreen extends StatelessWidget {
  final String motoId;

  const MotoQrScreen({super.key, required this.motoId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("QR Code de la moto")),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection("motos").doc(motoId).get(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.data!.exists) {
            return const Center(child: Text("Moto introuvable"));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final immatriculation = data["immatriculation"] ?? "Inconnue";
          final marque = data["marque"] ?? "Inconnue";
          final modele = data["modele"] ?? "Inconnu";
          final couleur = data["couleur"] ?? "Inconnue";
          final userId = data["userId"] ?? "";

          // ✅ Génération du QR standardisé
          final qrCodeData = "https://signalement-vol.app/moto/$motoId";

          return FutureBuilder<DocumentSnapshot>(
            future: FirebaseFirestore.instance.collection("users").doc(userId).get(),
            builder: (context, userSnapshot) {
              if (!userSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final userData = userSnapshot.data!.data() as Map<String, dynamic>? ?? {};
              final prenom = userData["prenom"] ?? "";
              final nom = userData["nom"] ?? "";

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
                    Text("Immatriculation : $immatriculation", style: const TextStyle(fontSize: 16)),
                    Text("Marque : $marque", style: const TextStyle(fontSize: 16)),
                    Text("Modèle : $modele", style: const TextStyle(fontSize: 16)),
                    Text("Couleur : $couleur", style: const TextStyle(fontSize: 16)),
                    const SizedBox(height: 20),
                    Text("Propriétaire : $prenom $nom", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 20),
                    const Text("QR Code généré automatiquement lors de l'enregistrement"),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
