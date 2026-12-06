import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sunu_zone/models/annonces.dart';

/// Remplace les Timestamp Firestore par des DateTime dans une map.
Map<String, dynamic> avecDates(Map<String, dynamic> donnees) {
  return donnees.map(
    (cle, valeur) =>
        MapEntry(cle, valeur is Timestamp ? valeur.toDate() : valeur),
  );
}

/// Convertit un document Firestore (seul ou issu d'une requête) en [Annonce].
Annonce annonceDepuisDocument(DocumentSnapshot<Map<String, dynamic>> document) {
  return Annonce.fromMap(document.id, avecDates(document.data() ?? {}));
}

/// Convertit un résultat de requête en liste, les plus récentes d'abord.
List<Annonce> annoncesDepuisInstantane(
  QuerySnapshot<Map<String, dynamic>> instantane,
) {
  final annonces = instantane.docs.map(annonceDepuisDocument).toList();
  annonces.sort((a, b) {
    final dateA = a.dateCreation ?? DateTime.now();
    final dateB = b.dateCreation ?? DateTime.now();
    return dateB.compareTo(dateA);
  });
  return annonces;
}
