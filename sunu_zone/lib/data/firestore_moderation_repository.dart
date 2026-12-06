import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sunu_zone/models/moderation.dart';
import 'firestore_mapping.dart';
import 'moderation_repository.dart';

class FirestoreModerationRepository implements ModerationRepository {
  FirestoreModerationRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Future<void> signaler(Signalement signalement) {
    return _firestore.collection('signalements').doc(signalement.id).set({
      ...signalement.toMap(),
      'dateCreation': FieldValue.serverTimestamp(),
    });
  }

  @override
  Stream<ProprietaireBloque?> blocageDe(String utilisateurId) {
    return _firestore.collection('bloques').doc(utilisateurId).snapshots().map((
      document,
    ) {
      final donnees = document.data();
      if (donnees == null) return null;
      return ProprietaireBloque.fromMap(document.id, avecDates(donnees));
    });
  }
}
