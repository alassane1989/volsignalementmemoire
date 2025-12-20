import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// 👉 importe ton helper FCM
import '../../main.dart'; // ou l’endroit où tu as défini updateFcmTokenAndZone

class RegisterScreen extends StatefulWidget {
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final nomCtrl = TextEditingController();
  final prenomCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final telCtrl = TextEditingController();
  final passCtrl = TextEditingController();

  bool loading = false;

  Future<void> register() async {
    if (nomCtrl.text.isEmpty ||
        prenomCtrl.text.isEmpty ||
        emailCtrl.text.isEmpty ||
        telCtrl.text.isEmpty ||
        passCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Veuillez remplir tous les champs")),
      );
      return;
    }

    try {
      setState(() => loading = true);

      // 🔑 Création du compte Firebase Auth
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailCtrl.text.trim(),
        password: passCtrl.text.trim(),
      );

      final uid = cred.user!.uid;

      // 🔑 Génération du QR code (ici on utilise simplement l'uid)
      final qrCodeData = uid;

      // 🔑 Sauvegarde dans Firestore
      await FirebaseFirestore.instance.collection("users").doc(uid).set({
        "id": uid,
        "nom": nomCtrl.text.trim(),
        "prenom": prenomCtrl.text.trim(),
        "email": emailCtrl.text.trim(),
        "telephone": telCtrl.text.trim(),
        "role": "citizen",
        "createdAt": DateTime.now(),
        "qrCodeData": qrCodeData, // ← Ajout du QR code
        "zone": "default", // ← zone par défaut (tu peux la changer plus tard)
      });

      // 🔔 Mise à jour du token FCM et abonnement aux topics
      await updateFcmTokenAndZone("default");

      // 🔁 Redirection vers l'accueil citoyen
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/');
      }
    } on FirebaseAuthException catch (e) {
      String message = "Erreur inconnue";

      if (e.code == "email-already-in-use") {
        message = "Cet email est déjà utilisé";
      } else if (e.code == "weak-password") {
        message = "Mot de passe trop faible";
      } else if (e.code == "invalid-email") {
        message = "Email invalide";
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Inscription"),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pushReplacementNamed(context, '/publicFeed');
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 24),
            Text(
              "Créer un compte",
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 24),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 32),

            TextField(
              controller: nomCtrl,
              decoration: InputDecoration(
                labelText: "Nom",
                prefixIcon: Icon(Icons.person),
              ),
            ),
            SizedBox(height: 16),

            TextField(
              controller: prenomCtrl,
              decoration: InputDecoration(
                labelText: "Prénom",
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            SizedBox(height: 16),

            TextField(
              controller: emailCtrl,
              decoration: InputDecoration(
                labelText: "Email",
                prefixIcon: Icon(Icons.email),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            SizedBox(height: 16),

            TextField(
              controller: telCtrl,
              decoration: InputDecoration(
                labelText: "Téléphone",
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
            ),
            SizedBox(height: 16),

            TextField(
              controller: passCtrl,
              decoration: InputDecoration(
                labelText: "Mot de passe",
                prefixIcon: Icon(Icons.lock),
              ),
              obscureText: true,
            ),
            SizedBox(height: 30),

            ElevatedButton(
              onPressed: loading ? null : register,
              child: loading
                  ? SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text("Créer mon compte"),
            ),
          ],
        ),
      ),
    );
  }
}
