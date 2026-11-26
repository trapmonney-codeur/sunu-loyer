import 'package:cloud_firestore/cloud_firestore.dart';

/// Applique des écritures par lots de 15 au plus.
///
/// Les règles de sécurité peuvent consulter d'autres documents (par exemple
/// pour vérifier qu'on est administrateur) ; Firestore limite ces accès à
/// 20 par écriture groupée. Des lots de 15 restent sous cette limite.
Future<void> appliquerParLots(
  FirebaseFirestore firestore,
  List<void Function(WriteBatch)> operations,
) async {
  const tailleLot = 15;

  for (var debut = 0; debut < operations.length; debut += tailleLot) {
    final fin = (debut + tailleLot < operations.length)
        ? debut + tailleLot
        : operations.length;

    final lot = firestore.batch();
    for (final operation in operations.sublist(debut, fin)) {
      operation(lot);
    }
    await lot.commit();
  }
}
