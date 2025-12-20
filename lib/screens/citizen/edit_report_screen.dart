import 'package:flutter/material.dart';
import '../../models/Report.dart';
import '../../services/report_service.dart';

class EditReportScreen extends StatefulWidget {
  final Report report;

  const EditReportScreen({required this.report});

  @override
  State<EditReportScreen> createState() => _EditReportScreenState();
}

class _EditReportScreenState extends State<EditReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reportService = ReportService();

  late String _selectedStatus;
  bool _loading = false;

  // ✅ Liste des statuts normalisés
  final List<String> _statusOptions = [
    "en_attente",
    "en_cours",
    "valide",
    "rejete",
    "resolu",
  ];

  @override
  void initState() {
    super.initState();
    // ✅ Normaliser la valeur initiale pour éviter l’erreur du Dropdown
    final raw = (widget.report.statut ?? "").trim().toLowerCase();
    if (_statusOptions.contains(raw)) {
      _selectedStatus = raw;
    } else {
      _selectedStatus = _statusOptions.first; // valeur par défaut
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    await _reportService.updateReportStatus(
      widget.report.id,
      _selectedStatus,
    );

    setState(() => _loading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Signalement mis à jour")),
    );

    Navigator.pop(context); // retour au détail
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Modifier le signalement")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                value: _selectedStatus,
                decoration: const InputDecoration(labelText: "Statut"),
                items: _statusOptions.map((s) {
                  // ✅ Libellés lisibles pour l’utilisateur
                  String label;
                  switch (s) {
                    case "en_attente":
                      label = "En attente";
                      break;
                    case "en_cours":
                      label = "En cours";
                      break;
                    case "valide":
                      label = "Validé";
                      break;
                    case "rejete":
                      label = "Rejeté";
                      break;
                    case "resolu":
                      label = "Résolu";
                      break;
                    default:
                      label = s;
                  }
                  return DropdownMenuItem(value: s, child: Text(label));
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedStatus = value);
                  }
                },
                validator: (v) =>
                    v == null || v.isEmpty ? "Sélectionnez un statut" : null,
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _save,
                  child: _loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Enregistrer"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
