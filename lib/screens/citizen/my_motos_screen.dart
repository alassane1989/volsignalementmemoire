import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

import '../../models/Moto.dart';
import '../../services/MotoService.dart';
import 'edit_moto_screen.dart';
import 'moto_qr_screen.dart'; // ✅ import écran QR

class MyMotosScreen extends StatelessWidget {
  final _motoService = MotoService();

  @override
  Widget build(BuildContext context) {
    final user = fb.FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text("Mes motos")),
      body: StreamBuilder<List<Moto>>(
        stream: _motoService.getMotosStream(user!.uid),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final motos = snapshot.data!;
          if (motos.isEmpty) {
            return const Center(child: Text("Aucune moto enregistrée"));
          }

          return ListView.builder(
            itemCount: motos.length,
            itemBuilder: (_, i) {
              final m = motos[i];
              return Dismissible(
                key: Key(m.id),
                background: Container(
                  color: Colors.red,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.only(left: 20),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                secondaryBackground: Container(
                  color: Colors.red,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                confirmDismiss: (direction) async {
                  return await showDialog(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text("Confirmation"),
                      content: const Text(
                        "Voulez-vous vraiment supprimer cette moto ?",
                      ),
                      actions: [
                        TextButton(
                          child: const Text("Annuler"),
                          onPressed: () => Navigator.of(context).pop(false),
                        ),
                        TextButton(
                          child: const Text(
                            "Supprimer",
                            style: TextStyle(color: Colors.red),
                          ),
                          onPressed: () => Navigator.of(context).pop(true),
                        ),
                      ],
                    ),
                  );
                },
                onDismissed: (_) async {
                  await _motoService.deleteMoto(m.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Moto supprimée")),
                  );
                },
                child: Card(
                  child: ListTile(
                    title: Text(
                      "${m.immatriculation} - ${m.marque} ${m.modele}",
                    ),
                    subtitle: Text("Couleur : ${m.couleur}"),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.qr_code),
                          tooltip: "Voir QR",
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MotoQrScreen(motoId: m.id),
                              ),
                            );
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit),
                          tooltip: "Modifier",
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => EditMotoScreen(moto: m),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
