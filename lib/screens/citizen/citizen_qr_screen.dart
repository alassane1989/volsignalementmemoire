import 'dart:io';
import 'dart:convert'; // ✅ pour jsonDecode
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_code_tools/qr_code_tools.dart'; // ✅ pour décoder un QR depuis une image

class CitizenQrScreen extends StatefulWidget {
  const CitizenQrScreen({super.key});

  @override
  State<CitizenQrScreen> createState() => _CitizenQrScreenState();
}

class _CitizenQrScreenState extends State<CitizenQrScreen> {
  String result = "";
  bool scanned = false; // éviter plusieurs détections
  File? _image;

  // ✅ Fonction pour importer une image et décoder le QR
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
      });

      try {
        final qrData = await QrCodeToolsPlugin.decodeFrom(pickedFile.path);
        if (qrData != null) {
          setState(() {
            result = qrData;
          });
          await _processQrCode(qrData);
        } else {
          _showPopup("Erreur", "Aucun QR détecté dans l'image");
        }
      } catch (e) {
        _showPopup("Erreur", "Erreur lors du décodage de l'image");
      }
    }
  }

  // ✅ Fonction commune pour traiter le QR (caméra ou image)
  Future<void> _processQrCode(String code) async {
    String status = "non_trouvée";

    try {
      if (code.startsWith("https://signalement-vol.app/")) {
        // ✅ Cas 1 : URL complète
        final uri = Uri.parse(code);
        final segments = uri.pathSegments;

        if (segments.isNotEmpty) {
          final type = segments[0]; // "user" ou "moto"
          final id = segments.length > 1 ? segments[1] : "";

          if (type == "user" && id.isNotEmpty) {
            final userDoc = await FirebaseFirestore.instance.collection('users').doc(id).get();
            if (userDoc.exists) {
              final data = userDoc.data()!;
              _showPopup("Utilisateur trouvé", "Nom : ${data['prenom']} ${data['nom']}");
              status = "utilisateur_trouvé";
            }
          } else if (type == "moto" && id.isNotEmpty) {
            final motoDoc = await FirebaseFirestore.instance.collection('motos').doc(id).get();
            if (motoDoc.exists) {
              final motoData = motoDoc.data()!;
              final userId = motoData['userId'];
              String ownerName = "";

              if (userId != null && userId.isNotEmpty) {
                final userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
                if (userDoc.exists) {
                  final userData = userDoc.data()!;
                  ownerName = "${userData['prenom']} ${userData['nom']}";
                }
              }

              _showPopup(
                "Moto trouvée",
                "Immatriculation : ${motoData['immatriculation']}\nPropriétaire : $ownerName",
              );
              status = "moto_trouvée";
            }
          }
        }
      } else if (code.startsWith("{")) {
        // ✅ Cas 2 : JSON
        final parsed = jsonDecode(code) as Map<String, dynamic>;
        final type = parsed["type"];
        final id = parsed["id"];

        if (type == "user") {
          final userDoc = await FirebaseFirestore.instance.collection('users').doc(id).get();
          if (userDoc.exists) {
            final data = userDoc.data()!;
            _showPopup("Utilisateur trouvé", "Nom : ${data['prenom']} ${data['nom']}");
            status = "utilisateur_trouvé";
          }
        } else if (type == "moto") {
          final motoDoc = await FirebaseFirestore.instance.collection('motos').doc(id).get();
          if (motoDoc.exists) {
            final motoData = motoDoc.data()!;
            final userId = motoData['userId'];
            String ownerName = "";

            if (userId != null && userId.isNotEmpty) {
              final userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
              if (userDoc.exists) {
                final userData = userDoc.data()!;
                ownerName = "${userData['prenom']} ${userData['nom']}";
              }
            }

            _showPopup(
              "Moto trouvée",
              "Immatriculation : ${motoData['immatriculation']}\nPropriétaire : $ownerName",
            );
            status = "moto_trouvée";
          }
        }
      } else {
        // ✅ Cas 3 : ID brut
        final motoDoc = await FirebaseFirestore.instance.collection('motos').doc(code).get();
        if (motoDoc.exists) {
          final motoData = motoDoc.data()!;
          final userId = motoData['userId'];
          String ownerName = "";

          if (userId != null && userId.isNotEmpty) {
            final userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
            if (userDoc.exists) {
              final userData = userDoc.data()!;
              ownerName = "${userData['prenom']} ${userData['nom']}";
            }
          }

          _showPopup(
            "Moto trouvée",
            "Immatriculation : ${motoData['immatriculation']}\nPropriétaire : $ownerName",
          );
          status = "moto_trouvée";
        } else {
          final userDoc = await FirebaseFirestore.instance.collection('users').doc(code).get();
          if (userDoc.exists) {
            final data = userDoc.data()!;
            _showPopup("Utilisateur trouvé", "Nom : ${data['prenom']} ${data['nom']}");
            status = "utilisateur_trouvé";
          } else {
            _showPopup("Erreur", "QR inconnu ou format invalide");
          }
        }
      }
    } catch (e) {
      _showPopup("Erreur", "Erreur lors du traitement du QR");
    }

    // ✅ Enregistrement du scan
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance.collection('scans_qr').add({
        'userId': user.uid,
        'qrCode': code,
        'timestamp': FieldValue.serverTimestamp(),
        'status': status,
      });
    }
  }

  // ✅ Fonction pour afficher une popup qui ne disparaît pas automatiquement
  void _showPopup(String title, String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              child: const Text("Fermer"),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Scanner un QR Code"),
        actions: [
          IconButton(
            icon: const Icon(Icons.image),
            tooltip: "Importer une image",
            onPressed: _pickImage,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 4,
            child: MobileScanner(
              onDetect: (BarcodeCapture capture) async {
                if (scanned) return;
                scanned = true;

                final List<Barcode> barcodes = capture.barcodes;
                if (barcodes.isEmpty) return;

                final String? code = barcodes.first.rawValue;
                if (code == null) return;

                setState(() {
                  result = code;
                });

                await _processQrCode(code);

                await Future.delayed(const Duration(seconds: 2));
                scanned = false;
              },
            ),
          ),
          Expanded(
            flex: 1,
            child: Center(
              child: Text(
                result.isEmpty ? "Scannez ou importez un QR code" : "Résultat : $result",
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ),
          if (_image != null)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Image.file(_image!, height: 150),
            ),
        ],
      ),
    );
  }
}
