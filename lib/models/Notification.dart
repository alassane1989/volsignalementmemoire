import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationItem {
  final String id;              // identifiant du document Firestore
  final String userId;          // utilisateur cible (ou "all" pour global)
  final String type;            // type de notification (vol, détection, info, etc.)
  final String title;           // titre de la notification
  final String message;         // contenu de la notification
  final bool lu;                // statut de lecture
  final DateTime dateHeure;     // date de création
  final String? zone;
  NotificationItem({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.message,
    this.lu = false,
    required this.dateHeure,
    this.zone,
  });

  /// ✅ Factory avec compatibilité Firestore (title/body/timestamp ou message/dateHeure)
factory NotificationItem.fromMap(Map<String, dynamic> map, String docId) {
  return NotificationItem(
    id: map['id'] ?? docId,                // 🔥 utilise l'id du doc si absent
    userId: map['userId'] ?? 'all',        // 🔥 par défaut global
    type: map['type'] ?? 'info',           // 🔥 type par défaut info
    title: map['title'] ?? 'Notification', // 🔥 récupère title ou valeur par défaut
    message: map['message'] ?? map['body'] ?? '', // 🔥 accepte message ou body
    lu: map['lu'] ?? false,                // 🔥 statut lecture
    dateHeure: (map['dateHeure'] is Timestamp)
        ? (map['dateHeure'] as Timestamp).toDate()
        : (map['timestamp'] is Timestamp)  // 🔥 accepte dateHeure ou timestamp
            ? (map['timestamp'] as Timestamp).toDate()
            : DateTime.now(),   
    zone: map['zone'],            // 🔥 fallback si rien
  );
}

  /// ✅ Conversion vers Map pour Firestore
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'type': type,
      'title': title,
      'message': message,
      'lu': lu,
      'dateHeure': Timestamp.fromDate(dateHeure),
      'zone': zone,
    };
  }
}
