import 'package:flutter/material.dart';
import '../../models/Moto.dart';
import '../../services/MotoService.dart';

class EditMotoScreen extends StatefulWidget {
  final Moto moto;

  const EditMotoScreen({required this.moto});

  @override
  State<EditMotoScreen> createState() => _EditMotoScreenState();
}

class _EditMotoScreenState extends State<EditMotoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _motoService = MotoService();

  late TextEditingController immatCtrl;
  late TextEditingController marqueCtrl;
  late TextEditingController modeleCtrl;
  late TextEditingController couleurCtrl;
  late TextEditingController anneeCtrl;

  @override
  void initState() {
    super.initState();
    immatCtrl = TextEditingController(text: widget.moto.immatriculation);
    marqueCtrl = TextEditingController(text: widget.moto.marque);
    modeleCtrl = TextEditingController(text: widget.moto.modele);
    couleurCtrl = TextEditingController(text: widget.moto.couleur);
    anneeCtrl = TextEditingController(text: widget.moto.annee);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final updatedMoto = Moto(
      id: widget.moto.id,
      userId: widget.moto.userId,
      immatriculation: immatCtrl.text.trim(),
      marque: marqueCtrl.text.trim(),
      modele: modeleCtrl.text.trim(),
      couleur: couleurCtrl.text.trim(),
      annee: anneeCtrl.text.trim(),
      numeroChassis: widget.moto.numeroChassis,
      documents: widget.moto.documents,
    );

    await _motoService.updateMoto(updatedMoto);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Moto mise à jour")),
      );
      Navigator.pop(context);
    }
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Confirmation"),
        content: const Text("Voulez-vous vraiment supprimer cette moto ?"),
        actions: [
          TextButton(
            child: const Text("Annuler"),
            onPressed: () => Navigator.pop(context, false),
          ),
          TextButton(
            child: const Text("Supprimer", style: TextStyle(color: Colors.red)),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _motoService.deleteMoto(widget.moto.id);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Moto supprimée")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2A3D),
        title: const Text("Modifier la moto"),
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

                // Bouton enregistrer
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save, color: Colors.white),
                    label: const Text("Enregistrer"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      textStyle: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Bouton supprimer
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _delete,
                    icon: const Icon(Icons.delete, color: Colors.white),
                    label: const Text("Supprimer"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      textStyle: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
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
