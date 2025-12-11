import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'police_menu.dart';

class PoliceDashboardScreen extends StatefulWidget {
  const PoliceDashboardScreen({super.key});

  @override
  _PoliceDashboardScreenState createState() => _PoliceDashboardScreenState();
}

class _PoliceDashboardScreenState extends State<PoliceDashboardScreen> {
  String selectedStatut = 'Tous';
  String selectedType = 'Tous';

  // Valeurs autorisées pour éviter tout mismatch
  static const List<String> statutOptions = ['Tous', 'à vérifier', 'valide', 'faux', 'résolu'];
  static const List<String> typeOptions = ['Tous', 'vol', 'document_perdu', 'autre'];

  Stream<QuerySnapshot<Map<String, dynamic>>> getReportsStream() {
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance
        .collection('reports')
        .orderBy('createdAt', descending: true);

    if (selectedStatut != 'Tous') {
      query = query.where('statut', isEqualTo: selectedStatut);
    }

    if (selectedType != 'Tous') {
      query = query.where('type', isEqualTo: selectedType);
    }

    return query.snapshots();
  }

  Color _statusColor(String statut) {
    switch (statut) {
      case 'valide':
        return Colors.green;
      case 'faux':
        return Colors.redAccent;
      case 'résolu':
        return Colors.blueGrey;
      case 'à vérifier':
      default:
        return Colors.orange;
    }
  }

  IconData _statusIcon(String statut) {
    switch (statut) {
      case 'valide':
        return Icons.check_circle;
      case 'faux':
        return Icons.cancel;
      case 'résolu':
        return Icons.done_all;
      case 'à vérifier':
      default:
        return Icons.hourglass_top;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer:  PoliceMenu(),
      appBar: AppBar(title: const Text("Dashboard Police")),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1A2A3D), Color(0xFF0F1E33)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Filtres
              Row(
                children: [
                  Expanded(
                    child: DropdownButton<String>(
                      value: selectedStatut,
                      isExpanded: true,
                      dropdownColor: const Color(0xFF1E3A5F),
                      items: statutOptions
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text("Statut : $s", style: const TextStyle(color: Colors.white)),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null && statutOptions.contains(val)) {
                          setState(() => selectedStatut = val);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButton<String>(
                      value: selectedType,
                      isExpanded: true,
                      dropdownColor: const Color(0xFF1E3A5F),
                      items: typeOptions
                          .map(
                            (t) => DropdownMenuItem(
                              value: t,
                              child: Text("Type : $t", style: const TextStyle(color: Colors.white)),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null && typeOptions.contains(val)) {
                          setState(() => selectedType = val);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Liste des signalements
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: getReportsStream(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData) {
                      return const Center(
                        child: Text(
                          "Aucun signalement trouvé",
                          style: TextStyle(color: Colors.white70),
                        ),
                      );
                    }

                    final reports = snapshot.data!.docs;

                    if (reports.isEmpty) {
                      return const Center(
                        child: Text(
                          "Aucun signalement trouvé",
                          style: TextStyle(color: Colors.white70),
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: reports.length,
                      // Ajout d'une key pour éviter les erreurs de réutilisation d'éléments
                      itemBuilder: (context, index) {
                        final doc = reports[index];
                        final data = doc.data();

                        final type = (data['type'] ?? 'Inconnu') as String;
                        final statut = (data['statut'] ?? 'à vérifier') as String;
                        final plaque = (data['plaque'] ?? '---') as String;

                        // createdAt peut être Timestamp ou null
                        DateTime? createdAt;
                        final rawCreatedAt = data['createdAt'];
                        if (rawCreatedAt is Timestamp) {
                          createdAt = rawCreatedAt.toDate();
                        } else if (rawCreatedAt is DateTime) {
                          createdAt = rawCreatedAt;
                        }

                        return Card(
                          key: ValueKey(doc.id),
                          color: const Color(0xFF1E3A5F),
                          child: ListTile(
                            leading: Icon(_statusIcon(statut), color: _statusColor(statut)),
                            title: Text("Type : $type", style: const TextStyle(color: Colors.white)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Plaque : $plaque", style: const TextStyle(color: Colors.white70)),
                                if (createdAt != null)
                                  Text(
                                    "Date : ${_formatDateTime(createdAt)}",
                                    style: const TextStyle(color: Colors.white38),
                                  ),
                              ],
                            ),
                            trailing: Text(
                              statut.toUpperCase(),
                              style: TextStyle(
                                color: _statusColor(statut),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onTap: () {
                              // Passer un payload clair et stable
                              Navigator.pushNamed(
                                context,
                                '/policeReportDetail',
                                arguments: {
                                  'id': doc.id,
                                  'data': data,
                                },
                              );
                            },
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    // Format simple: AAAA-MM-JJ HH:MM
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return "$y-$m-$d $hh:$mm";
  }
}
