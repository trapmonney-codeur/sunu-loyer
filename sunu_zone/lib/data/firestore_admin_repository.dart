import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sunu_zone/models/annonces.dart';
import 'package:sunu_zone/models/moderation.dart';
import 'admin_repository.dart';
import 'firestore_lots.dart';
import 'firestore_mapping.dart';

class FirestoreAdminRepository implements AdminRepository {
  FirestoreAdminRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _annonces =>
      _firestore.collection('annonces');

  CollectionReference<Map<String, dynamic>> get _signalements =>
      _firestore.collection('signalements');

  CollectionReference<Map<String, dynamic>> get _bloques =>
      _firestore.collection('bloques');

  @override
  Stream<bool> estAdministrateur(String utilisateurId) {
    return _firestore
        .collection('admins')
        .doc(utilisateurId)
        .snapshots()
        .map((document) => document.exists);
  }

  @override
  Stream<List<Annonce>> annoncesEnAttente() {
    return _annonces
        .where('statut', isEqualTo: StatutAnnonce.enAttente.name)
        .snapshots()
        .map((instantane) {
          // La conversion trie les plus récentes d'abord : on inverse.
          return annoncesDepuisInstantane(instantane).reversed.toList();
        });
  }

  @override
  Future<void> valider(String annonceId) {
    return _annonces.doc(annonceId).update({
      'statut': StatutAnnonce.publiee.name,
      'motifRefus': FieldValue.delete(),
    });
  }

  @override
  Future<void> refuser(String annonceId, String motif) {
    return _annonces.doc(annonceId).update({
      'statut': StatutAnnonce.refusee.name,
      'motifRefus': motif.trim(),
    });
  }

  @override
  Stream<List<Signalement>> signalementsOuverts() {
    return _signalements
        .where('statut', isEqualTo: StatutSignalement.ouvert.name)
        .snapshots()
        .map((instantane) {
          final liste = instantane.docs
              .map((doc) => Signalement.fromMap(doc.id, avecDates(doc.data())))
              .toList();
          liste.sort((a, b) {
            final dateA = a.dateCreation ?? DateTime.now();
            final dateB = b.dateCreation ?? DateTime.now();
            return dateA.compareTo(dateB);
          });
          return liste;
        });
  }

  @override
  Future<void> classerSignalement(String signalementId) {
    return _signalements.doc(signalementId).update({
      'statut': StatutSignalement.classe.name,
    });
  }

  @override
  Future<void> retirerAnnonce({
    required String annonceId,
    required String motif,
  }) async {
    final operations = <void Function(WriteBatch)>[];

    // On ne retire que les annonces encore actives (en attente ou publiées).
    final annonce = await _annonces.doc(annonceId).get();
    final statut = annonce.data()?['statut'];
    if (statut == StatutAnnonce.enAttente.name ||
        statut == StatutAnnonce.publiee.name) {
      operations.add(
        (lot) => lot.update(annonce.reference, {
          'statut': StatutAnnonce.refusee.name,
          'motifRefus': motif.trim(),
        }),
      );
    }

    final signalements = await _signalements
        .where('annonceId', isEqualTo: annonceId)
        .get();
    for (final document in signalements.docs) {
      if (document.data()['statut'] == StatutSignalement.ouvert.name) {
        operations.add(
          (lot) => lot.update(document.reference, {
            'statut': StatutSignalement.traite.name,
          }),
        );
      }
    }

    await appliquerParLots(_firestore, operations);
  }

  @override
  Future<void> bloquerProprietaire({
    required String proprietaireId,
    required String nom,
    required String telephone,
    required String motif,
  }) async {
    final motifPropre = motif.trim();
    final operations = <void Function(WriteBatch)>[
      (lot) => lot.set(_bloques.doc(proprietaireId), {
        'motif': motifPropre,
        'nom': nom,
        'telephone': telephone,
        'dateBlocage': FieldValue.serverTimestamp(),
      }),
    ];

    final annonces = await _annonces
        .where('proprietaireId', isEqualTo: proprietaireId)
        .get();
    for (final document in annonces.docs) {
      final statut = document.data()['statut'];
      if (statut == StatutAnnonce.enAttente.name ||
          statut == StatutAnnonce.publiee.name) {
        operations.add(
          (lot) => lot.update(document.reference, {
            'statut': StatutAnnonce.refusee.name,
            'motifRefus': 'Compte suspendu : $motifPropre',
          }),
        );
      }
    }

    final signalements = await _signalements
        .where('proprietaireId', isEqualTo: proprietaireId)
        .get();
    for (final document in signalements.docs) {
      if (document.data()['statut'] == StatutSignalement.ouvert.name) {
        operations.add(
          (lot) => lot.update(document.reference, {
            'statut': StatutSignalement.traite.name,
          }),
        );
      }
    }

    await appliquerParLots(_firestore, operations);
  }

  @override
  Stream<List<ProprietaireBloque>> proprietairesBloques() {
    return _bloques.snapshots().map((instantane) {
      final liste = instantane.docs
          .map(
            (doc) => ProprietaireBloque.fromMap(doc.id, avecDates(doc.data())),
          )
          .toList();
      liste.sort((a, b) {
        final dateA = a.dateBlocage ?? DateTime.now();
        final dateB = b.dateBlocage ?? DateTime.now();
        return dateB.compareTo(dateA);
      });
      return liste;
    });
  }

  @override
  Future<void> debloquer(String utilisateurId) {
    return _bloques.doc(utilisateurId).delete();
  }

  @override
  Stream<int> nombreATraiter() {
    late final StreamController<int> controleur;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? abonnementAnnonces;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
    abonnementSignalements;
    var nbAnnonces = 0;
    var nbSignalements = 0;

    void emettre() {
      if (!controleur.isClosed) controleur.add(nbAnnonces + nbSignalements);
    }

    controleur = StreamController<int>(
      onListen: () {
        abonnementAnnonces = _annonces
            .where('statut', isEqualTo: StatutAnnonce.enAttente.name)
            .snapshots()
            .listen((instantane) {
              nbAnnonces = instantane.size;
              emettre();
            }, onError: controleur.addError);
        abonnementSignalements = _signalements
            .where('statut', isEqualTo: StatutSignalement.ouvert.name)
            .snapshots()
            .listen((instantane) {
              nbSignalements = instantane.size;
              emettre();
            }, onError: controleur.addError);
      },
      onCancel: () async {
        await abonnementAnnonces?.cancel();
        await abonnementSignalements?.cancel();
      },
    );

    return controleur.stream;
  }
}
