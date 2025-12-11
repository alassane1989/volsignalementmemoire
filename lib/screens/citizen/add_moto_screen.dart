import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

import '../../models/Moto.dart';
import '../../models/MotoDocuments.dart';
import '../../services/MotoService.dart';

class AddMotoScreen extends StatefulWidget {
  @override
  State<AddMotoScreen> createState() => _AddMotoScreenState();
}

class _AddMotoScreenState extends State<AddMotoScreen> {
  final _formKey = GlobalKey<FormState>();

  final immatCtrl = TextEditingController();
  final marqueCtrl = TextEditingController();
  final modeleCtrl = TextEditingController();
  final couleurCtrl = TextEditingController();
  final anneeCtrl = TextEditingController();

  bool _loading = false;

  MotoDocuments docs = MotoDocuments.empty();
  final picker = ImagePicker();
  final _motoService = MotoService();

  Future<String> _uploadFile(XFile file, String folder) async {
    final ref = FirebaseStorage.instance.ref().child(
      "$folder/${DateTime.now().millisecondsSinceEpoch}.jpg",
    );
    await ref.putFile(File(file.path));
    return await ref.getDownloadURL();
  }

  void _showUploadMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A2A3D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.picture_as_pdf, color: Colors.lightBlueAccent),
              title: const Text("Carte grise", style: TextStyle(color: Colors.white)),
              onTap: () => _pickDoc("carteGrise"),
            ),
            ListTile(
              leading: const Icon(Icons.receipt, color: Colors.lightBlueAccent),
              title: const Text("Facture", style: TextStyle(color: Colors.white)),
              onTap: () => _pickDoc("facture"),
            ),
            ListTile(
              leading: const Icon(Icons.motorcycle, color: Colors.lightBlueAccent),
              title: const Text("Photo de la moto", style: TextStyle(color: Colors.white)),
              onTap: () => _pickDoc("photoMoto"),
            ),
            ListTile(
              leading: const Icon(Icons.confirmation_number, color: Colors.lightBlueAccent),
              title: const Text("Photo de la plaque", style: TextStyle(color: Colors.white)),
              onTap: () => _pickDoc("photoPlaque"),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDoc(String type) async {
    Navigator.pop(context);
    final XFile? file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;
    final url = await _uploadFile(file, "motos/$type");

    setState(() {
      if (type == "carteGrise") {
        docs = docs.copyWith(carteGriseUrl: url);
      } else if (type == "facture") {
        docs = docs.copyWith(factureUrl: url);
      } else if (type == "photoMoto") {
        docs = docs.copyWith(photoMotoUrl: url);
      } else if (type == "photoPlaque") {
        docs = docs.copyWith(photoPlaqueUrl: url);
      }
    });
  }

  Future<void> _saveMoto() async {
    if (!_formKey.currentState!.validate()) return;

    final user = fb.FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _loading = true);

    final moto = Moto(
      id: "",
      userId: user.uid,
      immatriculation: immatCtrl.text.trim(),
      marque: marqueCtrl.text.trim(),
      modele: modeleCtrl.text.trim(),
      couleur: couleurCtrl.text.trim(),
      annee: anneeCtrl.text.trim(),
      numeroChassis: "",
      documents: docs,
    );

    await _motoService.createMotoAuto(moto);

    setState(() => _loading = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Moto enregistrée avec succès")),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2A3D),
        title: const Text("Enregistrer une moto"),
        centerTitle: true,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1A2A3D), Color(0xFF0F1E33)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                _buildField(immatCtrl, "Immatriculation", Icons.confirmation_number),
                const SizedBox(height: 16),
                _buildField(marqueCtrl, "Marque", Icons.motorcycle),
                const SizedBox(height: 16),
                _buildField(modeleCtrl, "Modèle", Icons.build),
                const SizedBox(height: 16),
                _buildField(couleurCtrl, "Couleur", Icons.color_lens),
                const SizedBox(height: 16),
                _buildField(anneeCtrl, "Année", Icons.calendar_today,
                    keyboardType: TextInputType.number),
                const SizedBox(height: 24),

                // Bouton documents
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _showUploadMenu,
                    icon: const Icon(Icons.upload_file, color: Colors.white),
                    label: const Text("Ajouter documents"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      textStyle: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Bouton enregistrer
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _loading ? null : _saveMoto,
                    icon: const Icon(Icons.save, color: Colors.white),
                    label: _loading
                        ? const Text("Enregistrement...")
                        : const Text("Enregistrer"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      textStyle: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon,
      {TextInputType keyboardType = TextInputType.text}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.lightBlueAccent),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        filled: true,
        fillColor: Colors.white10,
        labelStyle: const TextStyle(color: Colors.white70),
      ),
      style: const TextStyle(color: Colors.white),
      validator: (v) => v == null || v.isEmpty ? "Champ obligatoire" : null,
    );
  }
}
