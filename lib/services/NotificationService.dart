import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/Notification.dart';
import '../models/Moto.dart';

class NotificationService {
  final CollectionReference<Map<String, dynamic>> notifRef =
      FirebaseFirestore.instance.collection('notifications');

  /// ✅ Envoi d'une notification vers Firestore
  Future<void> sendNotification(NotificationItem notif, {String target = "all"}) async {
    try {
      await notifRef.doc(notif.id).set({
        ...notif.toMap(),
        "target": target,
        "dateHeure": FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print("Erreur sendNotification: $e");
    }
  }

  /// ✅ Flux des notifications pour un utilisateur + global
  Stream<List<NotificationItem>> getUserNotificationsStream(String userId) {
    return notifRef
        .where('userId', whereIn: [userId, 'all']) // filtre pour l'utilisateur + global
        .orderBy('dateHeure', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => NotificationItem.fromMap(doc.data(), doc.id))
            .toList());
  }

  /// ✅ Marquer une notification comme lue
  Future<void> markAsRead(String notifId) async {
    try {
      await notifRef.doc(notifId).update({'lu': true});
    } catch (e) {
      print("Erreur markAsRead: $e");
    }
  }

  /// ✅ Supprimer une notification
  Future<void> deleteNotification(String id) async {
    try {
      await notifRef.doc(id).delete();
    } catch (e) {
      print("Erreur deleteNotification: $e");
    }
  }

  /// 🚨 Notification spéciale : moto volée
  Future<void> notifyStolenMoto(Moto moto) async {
    final notif = NotificationItem(
      id: moto.id,
      userId: "all",
      type: "vol",
      title: "Vol signalé à ${moto.zone ?? 'votre zone'}",
      message: "🚨 La moto ${moto.immatriculation} a été signalée volée.",
      lu: false,
      dateHeure: DateTime.now(),
    );

    await sendNotification(notif, target: "all");
  }

  /// ⚠️ Notification spéciale : détection BLE
  Future<void> notifyDetection(Moto moto, String deviceId) async {
    final notif = NotificationItem(
      id: "${moto.id}_${DateTime.now().millisecondsSinceEpoch}",
      userId: "all",
      type: "detection",
      title: "Moto détectée à ${moto.zone ?? 'votre zone'}",
      message: "⚠️ La moto ${moto.immatriculation} vient d’être repérée (deviceId: $deviceId).",
      lu: false,
      dateHeure: DateTime.now(),
    );

    // 🔔 Envoie aux citoyens et policiers
    await sendNotification(notif, target: "citizens");
    await sendNotification(notif, target: "police");
  }
}
