import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:hive/hive.dart';
import '../models/Report.dart';

class ReportService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String _collection = 'reports';
  final _offlineBox = Hive.box('offline_reports');

  /// 🔌 Vérifie la connexion Internet
  Future<bool> isConnected() async {
    final result = await Connectivity().checkConnectivity();
    return result != ConnectivityResult.none;
  }

  /// ✅ Crée un report avec ID auto et le stocke en ligne ou hors ligne
  Future<void> createReportAuto(Report report) async {
    final docRef = _db.collection(_collection).doc();
    final autoId = docRef.id;

    final reportWithId = Report(
      id: autoId,
      userId: report.userId,
      role: report.role,
      nom: report.nom,
      email: report.email,
      type: report.type,
      description: report.description,
      photo: report.photo,
      photos: report.photos,
      motoId: report.motoId,
      plaque: report.plaque,
      dateHeureVol: report.dateHeureVol,
      localisation: report.localisation,
      statut: report.statut,
      createdAt: report.createdAt,
      isValidated: false,
      isPublic: true,
      publicScore: 0,
      visibilityAt: Timestamp.now(),
      commentsCount: report.commentsCount,
    );

    if (await isConnected()) {
      await docRef.set(reportWithId.toMap());
      print("✅ Signalement en ligne avec ID : $autoId");
    } else {
      await _offlineBox.add(reportWithId.toJson());
      print("📦 Signalement hors ligne avec ID : $autoId");
    }
  }

  /// 🔁 Synchronise tous les reports hors ligne
  Future<void> syncOfflineReports() async {
    if (!await isConnected()) return;

    final reports = _offlineBox.values.toList();

    for (var json in reports) {
      try {
        final report = Report.fromJson(Map<String, dynamic>.from(json));
        await _db.collection(_collection).doc(report.id).set(report.toMap());
      } catch (e) {
        print("❌ Erreur de synchronisation : $e");
      }
    }

    await _offlineBox.clear();
    print("✅ Tous les signalements hors ligne ont été synchronisés");
  }

  /// ✅ Récupérer les reports d'un utilisateur (Stream temps réel)
  Stream<List<Report>> getReportsStream(String userId) {
    return _db
        .collection(_collection)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Report.fromMap(doc.data() ?? {}, doc.id))
            .toList());
  }

  /// ✅ Récupérer un report par ID
  Future<Report?> getReportById(String id) async {
    final doc = await _db.collection(_collection).doc(id).get();
    if (!doc.exists) return null;
    return Report.fromMap(doc.data() ?? {}, doc.id);
  }

  /// ✅ Récupérer les reports d'une moto
  Future<List<Report>> getReportsByMoto(String motoId) async {
    final snapshot = await _db
        .collection(_collection)
        .where('motoId', isEqualTo: motoId)
        .get();

    return snapshot.docs
        .map((doc) => Report.fromMap(doc.data() ?? {}, doc.id))
        .toList();
  }

  /// ✅ Vérifier une plaque
  Future<Report?> getReportByPlate(String plate) async {
    final query = await _db
        .collection(_collection)
        .where('plaque', isEqualTo: plate)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;
    return Report.fromMap(query.docs.first.data() ?? {}, query.docs.first.id);
  }

  /// ✅ Mettre à jour le statut
  Future<void> updateReportStatus(String reportId, String newStatus) async {
    try {
      await _db.collection(_collection).doc(reportId).update({
        'statut': newStatus,
      });
    } catch (e) {
      print("Erreur updateReportStatus: $e");
    }
  }

  /// ✅ Supprimer un report
  Future<void> deleteReport(String id) async {
    try {
      await _db.collection(_collection).doc(id).delete();
    } catch (e) {
      print("Erreur deleteReport: $e");
    }
  }

  /// ✅ Récupérer tous les reports
  Future<List<Report>> getAllReports() async {
    final snapshot = await _db.collection(_collection).get();
    return snapshot.docs
        .map((doc) => Report.fromMap(doc.data() ?? {}, doc.id))
        .toList();
  }

  /// ✅ Stream global (Police/Admin)
  Stream<List<Report>> getAllReportsStream() {
    return _db.collection(_collection).snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => Report.fromMap(doc.data() ?? {}, doc.id)).toList());
  }

  /// ✅ Publier un report dans l’espace public
  Future<void> publishReport(String reportId) async {
    await _db.collection(_collection).doc(reportId).update({
      'isPublic': true,
      'visibilityAt': Timestamp.now(),
    });
  }

  /// ✅ Valider un report
  Future<void> validateReport(String reportId) async {
    await _db.collection(_collection).doc(reportId).update({
      'isValidated': true,
    });
  }

  /// ✅ Incrémenter le score de popularité
  Future<void> incrementPublicScore(String reportId, int value) async {
    await _db.collection(_collection).doc(reportId).update({
      'publicScore': FieldValue.increment(value),
    });
  }

  /// ✅ Récupérer les reports publics
  Stream<List<Report>> getPublicReportsStream() {
    return _db
        .collection(_collection)
        .where('isPublic', isEqualTo: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Report.fromMap(doc.data() ?? {}, doc.id)).toList());
  }
}
