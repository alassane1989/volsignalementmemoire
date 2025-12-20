import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CommentsScreen extends StatefulWidget {
  final String reportId;
  const CommentsScreen({required this.reportId});

  @override
  State<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends State<CommentsScreen> {
  final _controller = TextEditingController();
  final _auth = FirebaseAuth.instance;

  Future<void> _addComment(String text) async {
    final user = _auth.currentUser;
    final userId = user?.uid ?? "guest_${DateTime.now().millisecondsSinceEpoch}";
    final displayName = user?.email ?? "Invité";

    final reportRef = FirebaseFirestore.instance
        .collection('reports')
        .doc(widget.reportId);

    // ✅ Ajouter le commentaire
    await reportRef.collection('comments').add({
      'text': text,
      'userId': userId,
      'author': displayName,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // ✅ Incrémenter le compteur
    await reportRef.update({
      'commentsCount': FieldValue.increment(1),
    });
  }

  Future<void> _deleteComment(String commentId) async {
    final reportRef = FirebaseFirestore.instance
        .collection('reports')
        .doc(widget.reportId);

    // ✅ Supprimer le commentaire
    await reportRef.collection('comments').doc(commentId).delete();

    // ✅ Décrémenter le compteur
    await reportRef.update({
      'commentsCount': FieldValue.increment(-1),
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser;
    final currentUid = currentUser?.uid;

    return Scaffold(
      appBar: AppBar(title: const Text("Commentaires")),
      body: Column(
        children: [
          // ✅ Liste des commentaires
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('reports')
                  .doc(widget.reportId)
                  .collection('comments')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text("Aucun commentaire"));
                }

                final comments = snapshot.data!.docs;
                return ListView.builder(
                  itemCount: comments.length,
                  itemBuilder: (_, i) {
                    final c = comments[i].data() as Map<String, dynamic>;
                    final commentId = comments[i].id;

                    final isAuthor = c['userId'] == currentUid;
                    final isAdmin = currentUser != null && c['role'] == "admin";
                    // ⚠️ Tu peux adapter la logique admin (par ex. stocker role dans Firestore user)

                    return ListTile(
                      leading: const Icon(Icons.person),
                      title: Text(c['text'] ?? ""),
                      subtitle: Text("Par ${c['author'] ?? 'inconnu'}"),
                      trailing: (isAuthor || isAdmin)
                          ? IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () async {
                                await _deleteComment(commentId);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text("Commentaire supprimé")),
                                );
                              },
                            )
                          : null,
                    );
                  },
                );
              },
            ),
          ),

          // ✅ Champ pour écrire un commentaire (invité ou connecté)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: "Écrire un commentaire...",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () async {
                    final text = _controller.text.trim();
                    if (text.isEmpty) return;
                    await _addComment(text);
                    _controller.clear();
                  },
                  child: const Text("Envoyer"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
