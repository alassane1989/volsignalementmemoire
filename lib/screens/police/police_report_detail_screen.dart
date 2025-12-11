import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PoliceReportDetailScreen extends StatelessWidget {
  const PoliceReportDetailScreen({super.key});

  Future<void> _updateStatut(BuildContext context, String reportId, String statut) async {
    await FirebaseFirestore.instance.collection('reports').doc(reportId).update({
      'statut': statut,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Snackbar de confirmation
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Signalement marqué comme $statut")),
    );
  }

  void _showConfirmationDialog(BuildContext context, String reportId, String statut) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Confirmer l'action"),
        content: Text("Voulez-vous vraiment marquer ce signalement comme $statut ?"),
        actions: [
          TextButton(
            child: const Text("Annuler"),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          ElevatedButton(
            child: const Text("Confirmer"),
            onPressed: () async {
              Navigator.of(ctx).pop(); // Ferme le pop-up
              await _updateStatut(context, reportId, statut);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    final String reportId = args['id'] as String;
    final Map<String, dynamic> data = args['data'] as Map<String, dynamic>;

    final String type = data['type'] ?? 'Inconnu';
    final String plaque = data['plaque'] ?? '---';
    final String description = data['description'] ?? 'Pas de description';
    final String statut = data['statut'] ?? 'à vérifier';
    final DateTime? createdAt = (data['createdAt'] is Timestamp)
        ? (data['createdAt'] as Timestamp).toDate()
        : null;

    return Scaffold(
      appBar: AppBar(title: const Text("Détail du signalement")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Type : $type", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text("Plaque : $plaque", style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            Text("Description : $description", style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            Text("Statut actuel : $statut", style: const TextStyle(fontSize: 16, color: Colors.blueGrey)),
            const SizedBox(height: 8),
            if (createdAt != null)
              Text("Créé le : ${createdAt.toLocal()}",
                  style: const TextStyle(fontSize: 14, color: Colors.grey)),
            const Spacer(),

            // Boutons avec pop-up
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  icon: const Icon(Icons.check_circle, color: Colors.white),
                  label: const Text("Valider"),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                  onPressed: () => _showConfirmationDialog(context, reportId, "valide"),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.cancel, color: Colors.white),
                  label: const Text("Faux"),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                  onPressed: () => _showConfirmationDialog(context, reportId, "faux"),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.done_all, color: Colors.white),
                  label: const Text("Résolu"),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey),
                  onPressed: () => _showConfirmationDialog(context, reportId, "résolu"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
