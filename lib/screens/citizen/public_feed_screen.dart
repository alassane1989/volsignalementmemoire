import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart'; // ✅ Ajout pour partage natif

import '../../models/Report.dart';
import '../../services/report_service.dart';
import '../../services/likes_service.dart';
import '../../services/comments_service.dart';
import '../../services/abuse_flags_service.dart';
import 'report_detail_screen.dart';
import 'comments_screen.dart';

class PublicFeedScreen extends StatelessWidget {
  final _reportService = ReportService();
  final _likesService = LikesService();
  final _commentsService = CommentsService();
  final _abuseService = AbuseFlagsService();

  @override
  Widget build(BuildContext context) {
    final user = fb.FirebaseAuth.instance.currentUser;
    final userRole = user != null ? "citizen" : "guest";
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(title: const Text("Signalements publics")),
      body: StreamBuilder<List<Report>>(
        stream: _reportService.getPublicReportsStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError)
            return const Center(child: Text("Erreur de chargement"));
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());

          final reports = snapshot.data!;
          if (reports.isEmpty)
            return const Center(
              child: Text("Aucun signalement public disponible"),
            );

          // ✅ Tri par date : dernier en haut
          reports.sort((a, b) => b.dateHeureVol.compareTo(a.dateHeureVol));

          return ListView.builder(
            itemCount: reports.length,
            itemBuilder: (_, i) {
              final r = reports[i];
              final photoUrl = r.photos.isNotEmpty ? r.photos.first : r.photo;
              final date = DateFormat(
                "dd MMM yyyy - HH:mm",
              ).format(r.dateHeureVol);

              return Card(
                margin: EdgeInsets.symmetric(
                  horizontal: screenWidth < 600 ? 12 : 24,
                  vertical: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ✅ En-tête du signalement
                    ListTile(
                      leading: photoUrl.isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.network(
                                photoUrl,
                                width: screenWidth < 600 ? 55 : 80,
                                height: screenWidth < 600 ? 55 : 80,
                                fit: BoxFit.cover,
                              ),
                            )
                          : CircleAvatar(
                              backgroundColor: Colors.blueGrey,
                              child: const Icon(
                                Icons.report,
                                color: Colors.white,
                              ),
                            ),
                      title: Text(
                        r.type.toUpperCase(),
                        style: TextStyle(
                          fontSize: screenWidth < 600 ? 16 : 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.description,
                            style: TextStyle(
                              fontSize: screenWidth < 600 ? 14 : 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            r.isValidated
                                ? "✅ Validé par la police"
                                : "⏳ En attente de validation",
                            style: TextStyle(
                              color: r.isValidated
                                  ? Colors.green
                                  : Colors.orange,
                              fontWeight: FontWeight.bold,
                              fontSize: screenWidth < 600 ? 12 : 14,
                            ),
                          ),
                          Text(
                            "Statut : ${r.statut}",
                            style: TextStyle(
                              fontSize: screenWidth < 600 ? 12 : 14,
                            ),
                          ),
                          Text(
                            "Date : $date",
                            style: TextStyle(
                              fontSize: screenWidth < 600 ? 12 : 14,
                            ),
                          ),
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        if (userRole == "guest") {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                "Connectez-vous pour voir les détails",
                              ),
                            ),
                          );
                          Navigator.pushNamed(context, '/login');
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  ReportDetailScreen(reportId: r.id),
                            ),
                          );
                        }
                      },
                    ),

                    const Divider(),

                    // ✅ Barre d’actions sociales responsive
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        children: [
                          // ✅ Like
                        /*  Expanded(
                            child: IconButton(
                              icon: const Icon(Icons.thumb_up_alt_outlined),
                              iconSize: screenWidth < 600 ? 24 : 30,
                              onPressed: () {
                                if (userRole == "guest") {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        "Connectez-vous pour aimer un signalement",
                                      ),
                                    ),
                                  );
                                  Navigator.pushNamed(context, '/login');
                                } else {
                                  _likesService.likeReport(r.id, user!.uid);
                                }
                              },
                              tooltip: "J’aime",
                            ),
                          ),*/

                          // ✅ Commenter (activé même pour invités en lecture seule)
                          Expanded(
                            child: Column(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.comment_outlined),
                                  iconSize: screenWidth < 600 ? 24 : 30,
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            CommentsScreen(reportId: r.id),
                                      ),
                                    );
                                  },
                                  tooltip: "Commenter",
                                ),
                                Text(
                                  "${r.commentsCount ?? 0}",
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          ),

                          // ✅ Partager sur réseaux sociaux
                          Expanded(
                            child: IconButton(
                              icon: const Icon(Icons.share_outlined),
                              iconSize: screenWidth < 600 ? 24 : 30,
                              onPressed: () => _shareReport(context, r),
                              tooltip: "Partager",
                            ),
                          ),

                          // ✅ Signaler abus
                          Expanded(
                            child: Column(
                              children: [
                                StreamBuilder<bool>(
                                  stream: _likesService.hasLiked(
                                    r.id,
                                    user?.uid ?? "",
                                  ),
                                  builder: (context, snapshot) {
                                    final hasLiked = snapshot.data ?? false;
                                    return IconButton(
                                      icon: Icon(
                                        hasLiked
                                            ? Icons.thumb_up
                                            : Icons.thumb_up_alt_outlined,
                                        color: hasLiked
                                            ? Colors.blue
                                            : null, // ✅ bleu si liké
                                      ),
                                      iconSize: screenWidth < 600 ? 24 : 30,
                                      onPressed: () {
                                        if (userRole == "guest") {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                "Connectez-vous pour aimer un signalement",
                                              ),
                                            ),
                                          );
                                          Navigator.pushNamed(
                                            context,
                                            '/login',
                                          );
                                        } else {
                                          if (hasLiked) {
                                            _likesService.unlikeReport(
                                              r.id,
                                              user!.uid,
                                            ); // ✅ delike
                                          } else {
                                            _likesService.likeReport(
                                              r.id,
                                              user!.uid,
                                            ); // ✅ like
                                          }
                                        }
                                      },
                                      tooltip: hasLiked
                                          ? "Je n’aime plus"
                                          : "J’aime",
                                    );
                                  },
                                ),
                                StreamBuilder<int>(
                                  stream: _likesService.likeCount(r.id),
                                  builder: (context, snapshot) {
                                    final count = snapshot.data ?? 0;
                                    return Text(
                                      "$count",
                                      style: const TextStyle(fontSize: 12),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  // ✅ Ouvrir écran commentaires (lecture seule pour invités)
  void _openComments(BuildContext context, String reportId) {
    showModalBottomSheet(
      context: context,
      builder: (_) => StreamBuilder<List<Map<String, dynamic>>>(
        stream: _commentsService.commentsStream(reportId),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());
          final comments = snapshot.data!;
          return ListView(
            children: comments
                .map(
                  (c) => ListTile(
                    title: Text(c['text']),
                    subtitle: Text("Par ${c['userId']}"),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }

  // ✅ Partage natif via share_plus
  void _shareReport(BuildContext context, Report r) {
    final text =
        "🚨 Signalement ${r.type.toUpperCase()} : ${r.description}\n"
        "Statut : ${r.statut}\n"
        "Date : ${DateFormat("dd MMM yyyy - HH:mm").format(r.dateHeureVol)}";
    Share.share(text); // ✅ partage sur WhatsApp, Facebook, TikTok, etc.
  }
}
