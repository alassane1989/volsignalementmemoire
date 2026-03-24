import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import '../../models/Report.dart';
import '../../services/report_service.dart';
import '../../services/likes_service.dart';
import '../../services/comments_service.dart';
import '../../services/abuse_flags_service.dart';
import 'edit_report_screen.dart';
import 'comments_screen.dart';
import '../../utils/date_formatter.dart';

class ReportDetailScreen extends StatefulWidget {
  final String reportId;

  const ReportDetailScreen({required this.reportId, super.key});

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  final _reportService = ReportService();
  final _likesService = LikesService();
  final _commentsService = CommentsService();
  final _abuseService = AbuseFlagsService();
  
  Report? _report;
  bool _isLoading = true;
  bool _isLiked = false;
  int _likeCount = 0;
  int _commentCount = 0;

  final _dateFormat = DateFormat('dd MMMM yyyy à HH:mm', 'fr_FR');
  final _shortDateFormat = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    
    final r = await _reportService.getReportById(widget.reportId);
    
    if (mounted) {
      setState(() {
        _report = r;
        _isLoading = false;
        _commentCount = r?.commentsCount ?? 0;
      });
      
      if (r != null) {
        _loadLikeStatus();
        _loadLikeCount();
      }
    }
  }

  String _formatDate(DateTime date) {
    try {
      return DateFormatter.formatFull(date);
    } catch (e) {
      return _dateFormat.format(date);
    }
  }

  String _formatShortDate(DateTime date) {
    try {
      return DateFormatter.formatShort(date);
    } catch (e) {
      return _shortDateFormat.format(date);
    }
  }

  void _loadLikeStatus() {
    final user = fb.FirebaseAuth.instance.currentUser;
    if (user != null && _report != null) {
      _likesService.hasLiked(_report!.id, user.uid).listen((liked) {
        if (mounted) setState(() => _isLiked = liked);
      });
    }
  }

  void _loadLikeCount() {
    if (_report != null) {
      _likesService.likeCount(_report!.id).listen((count) {
        if (mounted) setState(() => _likeCount = count);
      });
    }
  }

  Future<void> _toggleLike() async {
    final user = fb.FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showLoginRequiredDialog();
      return;
    }
    
    if (_isLiked) {
      await _likesService.unlikeReport(_report!.id, user.uid);
    } else {
      await _likesService.likeReport(_report!.id, user.uid);
    }
  }

  void _showLoginRequiredDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Connexion requise"),
        content: const Text("Connectez-vous pour aimer ce signalement"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Annuler"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushNamed(context, '/login');
            },
            child: const Text("Se connecter"),
          ),
        ],
      ),
    );
  }

  void _shareReport() async {
    if (_report == null) return;
    
    final r = _report!;
    final String shareText = """
🚨 SIGNALEMENT - ${r.type.toUpperCase()}

📝 Description: ${r.description}
📍 Lieu: ${r.localisation.latitude}, ${r.localisation.longitude}
📅 Date: ${_formatDate(r.dateHeureVol)}
🏷️ Statut: ${_getStatusLabel(r.statut)}

Partagé depuis l'application Signalement de Vol
    """;
    
    await Share.share(shareText);
  }

  void _showAbuseDialog() {
    final user = fb.FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showLoginRequiredDialog();
      return;
    }
    
    final reasons = [
      "Contenu inapproprié",
      "Information fausse",
      "Signalement abusif",
      "Harcèlement",
      "Autre"
    ];
    
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                "Signaler un abus",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(),
            ...reasons.asMap().entries.map((entry) => ListTile(
              key: ValueKey('abuse_reason_${entry.key}'),
              leading: const Icon(Icons.flag, color: Colors.red),
              title: Text(entry.value),
              onTap: () async {
                Navigator.pop(ctx);
                await _abuseService.flagReport(
                  _report!.id,
                  user.uid,
                  entry.value,
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Signalement d'abus envoyé"),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
            )),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Color _statusColor(String statut) {
    switch (statut) {
      case "valide":
        return Colors.green;
      case "en_cours":
        return Colors.blue;
      case "resolu":
        return Colors.green.shade800;
      case "rejete":
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  String _getStatusLabel(String statut) {
    switch (statut) {
      case "valide":
        return "Validé";
      case "en_cours":
        return "En cours d'enquête";
      case "resolu":
        return "Résolu";
      case "rejete":
        return "Rejeté";
      default:
        return "En attente de vérification";
    }
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Supprimer"),
        content: const Text("Voulez-vous vraiment supprimer ce signalement ?"),
        actions: [
          TextButton(
            child: const Text("Annuler"),
            onPressed: () => Navigator.pop(ctx, false),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Supprimer"),
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _reportService.deleteReport(_report!.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Signalement supprimé"),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_report == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Signalement")),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text("Signalement introuvable"),
            ],
          ),
        ),
      );
    }

    final r = _report!;
    final user = fb.FirebaseAuth.instance.currentUser;
    final isOwner = user?.uid == r.userId;
    final photoUrl = r.photos.isNotEmpty ? r.photos.first : r.photo;

    return Scaffold(
      backgroundColor: const Color(0xFF0F1E33),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2A3D),
        title: const Text("Détail du signalement"),
        actions: [
          if (isOwner)
            IconButton(
              key: const Key('edit_button'),
              icon: const Icon(Icons.edit),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EditReportScreen(report: r),
                  ),
                ).then((_) => _load());
              },
            ),
          if (isOwner)
            IconButton(
              key: const Key('delete_button'),
              icon: const Icon(Icons.delete),
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1A2A3D), Color(0xFF0F1E33)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Type et statut
              Row(
                children: [
                  _buildTypeChip(r.type),
                  const SizedBox(width: 12),
                  _buildStatusChip(r.statut),
                ],
              ),
              const SizedBox(height: 16),

              // Description
              Text(
                "Description :",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                r.description,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),

              // Plaque si véhicule
              if (r.type == "vehicule" && r.plaque != null) ...[
                Text(
                  "Plaque : ${r.plaque}",
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Informations invité
              if (r.role == "guest" && r.nom != null) ...[
                Text(
                  "Nom : ${r.nom}",
                  style: const TextStyle(color: Colors.white),
                ),
                Text(
                  "Email : ${r.email ?? '-'}",
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 12),
              ],

              // Statut avec couleur
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: _statusColor(r.statut),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "Statut : ${r.statut}",
                    style: const TextStyle(fontSize: 18, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Date formatée
              Text(
                "Date : ${_formatDate(r.dateHeureVol)}",
                style: const TextStyle(fontSize: 16, color: Colors.white70),
              ),
              const SizedBox(height: 12),

              // Localisation
              Text(
                "Localisation :",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                "${r.localisation.latitude}, ${r.localisation.longitude}",
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),

              // Photos
              Text(
                "Photos :",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 8),

              // Photo principale
              if (photoUrl.isNotEmpty)
                GestureDetector(
                  onTap: () => _showFullImage(photoUrl),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      photoUrl,
                      width: double.infinity,
                      height: 200,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        height: 200,
                        color: Colors.grey.shade800,
                        child: const Icon(Icons.broken_image, size: 48, color: Colors.white54),
                      ),
                    ),
                  ),
                ),

              // Photos supplémentaires - Correction avec Widget unique
              if (r.photos.length > 1) ...[
                const SizedBox(height: 12),
                const Text(
                  "Photos supplémentaires :",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 100,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: r.photos.length - 1,
                    itemBuilder: (context, index) {
                      final url = r.photos[index + 1];
                      // ✅ Clé unique avec index et URL
                      return Container(
                        key: ValueKey('extra_photo_${widget.reportId}_$index'),
                        margin: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => _showFullImage(url),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              url,
                              width: 100,
                              height: 100,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 100,
                                height: 100,
                                color: Colors.grey.shade800,
                                child: const Icon(Icons.broken_image, color: Colors.white54),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Barre d'actions
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A2A3D),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blueAccent.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildActionButton(
                      icon: _isLiked ? Icons.favorite : Icons.favorite_border,
                      label: "$_likeCount",
                      color: _isLiked ? Colors.red : Colors.lightBlueAccent,
                      onTap: _toggleLike,
                    ),
                    Container(width: 1, height: 40, color: Colors.white24),
                    _buildActionButton(
                      icon: Icons.comment,
                      label: "$_commentCount",
                      color: Colors.lightBlueAccent,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CommentsScreen(reportId: r.id),
                          ),
                        );
                        _load();
                      },
                    ),
                    Container(width: 1, height: 40, color: Colors.white24),
                    _buildActionButton(
                      icon: Icons.share,
                      label: "Partager",
                      color: Colors.lightBlueAccent,
                      onTap: _shareReport,
                    ),
                    Container(width: 1, height: 40, color: Colors.white24),
                    _buildActionButton(
                      icon: Icons.flag,
                      label: "Signaler",
                      color: Colors.lightBlueAccent,
                      onTap: _showAbuseDialog,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Date de création
              Text(
                "Signalé le : ${_formatDate(r.createdAt)}",
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.white54,
                ),
              ),
              const SizedBox(height: 8),

              // ID Signalement
              Text(
                "ID: ${r.id}",
                style: const TextStyle(
                  fontSize: 10,
                  color: Colors.white38,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeChip(String type) {
    Map<String, dynamic> typeConfig = {
      'vehicule': {'icon': Icons.directions_car, 'label': 'Véhicule'},
      'document': {'icon': Icons.description, 'label': 'Document'},
      'objet': {'icon': Icons.work, 'label': 'Objet'},
      'cambriolage': {'icon': Icons.home_work, 'label': 'Cambriolage'},
    };
    
    final config = typeConfig[type] ?? {'icon': Icons.report, 'label': type};
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.blueAccent.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blueAccent.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(config['icon'], size: 16, color: Colors.lightBlueAccent),
          const SizedBox(width: 6),
          Text(
            config['label'],
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.lightBlueAccent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String statut) {
    final color = _statusColor(statut);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        _getStatusLabel(statut),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFullImage(String url) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 4.0,
          child: Image.network(
            url,
            fit: BoxFit.contain,
            width: double.infinity,
            height: double.infinity,
          ),
        ),
      ),
    );
  }
}