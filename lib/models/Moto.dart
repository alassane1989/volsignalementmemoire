import 'MotoDocuments.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class Moto {
  final String id;
  final String userId;
  final String immatriculation;
  final String marque;
  final String modele;
  final String couleur;
  final String annee;
  final String? numeroChassis;
  final String? deviceId; // 🔥 identifiant balise BLE
  final String status; // 🔥 état de la moto (active, volée, retrouvée)
  final DateTime? createdAt; // 🔥 date d’enregistrement
  final DateTime? updatedAt; // 🔥 dernière mise à jour
  final MotoDocuments documents;
   final String? zone; 

  Moto({
    required this.id,
    required this.userId,
    required this.immatriculation,
    required this.marque,
    required this.modele,
    required this.couleur,
    required this.annee,
    this.numeroChassis,
    this.deviceId,
    this.status = "active",
    this.createdAt,
    this.updatedAt,
    required this.documents,
    this.zone,
  });

  /// ✅ Factory avec docId en paramètre
  factory Moto.fromMap(Map<String, dynamic> map, String docId) {
    return Moto(
      id: map['id'] ?? docId,
      userId: map['userId'] ?? '',
      immatriculation: map['immatriculation'] ?? '',
      marque: map['marque'] ?? '',
      modele: map['modele'] ?? '',
      couleur: map['couleur'] ?? '',
      annee: map['annee'] ?? '',
      numeroChassis: map['numeroChassis'],
      deviceId: map['deviceId'],
      status: map['status'] ?? 'active',
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: map['updatedAt'] != null
          ? (map['updatedAt'] as Timestamp).toDate()
          : null,
      documents: MotoDocuments.fromMap(map['documents'] ?? {}),
    
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'immatriculation': immatriculation,
      'marque': marque,
      'modele': modele,
      'couleur': couleur,
      'annee': annee,
      'numeroChassis': numeroChassis,
      'deviceId': deviceId,
      'status': status,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'documents': documents.toMap(),
      'zone':zone,
    };
  }
}
