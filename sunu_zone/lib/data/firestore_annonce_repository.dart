import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sunu_zone/models/annonces.dart';
import 'annonce_repository.dart';
import 'firestore_mapping.dart';
import 'firestore_lots.dart';

class FirestoreAnnonceRepository implements AnnonceRepository {
  FirestoreAnnonceRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('annonces');

  @override
  Future<void> mettreAJourNomProprietaire(
    String proprietaireId,
    String nom,
  ) async {
    final annonces = await _collection
        .where('proprietaireId', isEqualTo: proprietaireId)
        .get();

    final operations = <void Function(WriteBatch)>[];
    for (final document in annonces.docs) {
      if (document.data()['proprietaire'] == nom) continue;
      operations.add(
        (lot) => lot.update(document.reference, {'proprietaire': nom}),
      );
    }

    await appliquerParLots(_firestore, operations);
  }

  @override
  Stream<List<Annonce>> annoncesPubliees() {
    return _collection
        .where('statut', isEqualTo: StatutAnnonce.publiee.name)
        .snapshots()
        .map(annoncesDepuisInstantane);
  }

  @override
  Future<Annonce?> annonce(String id) async {
    final document = await _collection.doc(id).get();
    if (!document.exists) return null;
    return annonceDepuisDocument(document);
  }

  @override
  Stream<List<Annonce>> annoncesDuProprietaire(String proprietaireId) {
    return _collection
        .where('proprietaireId', isEqualTo: proprietaireId)
        .snapshots()
        .map(annoncesDepuisInstantane);
  }

  @override
  Future<String> publier(Annonce annonce) async {
    final document = await _collection.add({
      ...annonce.toMap(),
      'dateCreation': FieldValue.serverTimestamp(),
    });
    return document.id;
  }

  @override
  Future<void> modifier(Annonce annonce) {
    return _collection.doc(annonce.id).update({
      ...annonce.toMapContenu(),
      'statut': StatutAnnonce.enAttente.name,
    });
  }

  @override
  Future<void> changerStatut(String id, StatutAnnonce statut) {
    return _collection.doc(id).update({'statut': statut.name});
  }

  @override
  Future<void> supprimer(String id) => _collection.doc(id).delete();

  @override
  Future<void> supprimerAnnoncesDuProprietaire(String proprietaireId) async {
    final annonces = await _collection
        .where('proprietaireId', isEqualTo: proprietaireId)
        .get();

    final operations = <void Function(WriteBatch)>[];
    for (final document in annonces.docs) {
      operations.add((lot) => lot.delete(document.reference));
    }

    await appliquerParLots(_firestore, operations);
  }
}
