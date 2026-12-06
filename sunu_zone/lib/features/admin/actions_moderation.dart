import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sunu_zone/data/depots.dart';
import 'package:sunu_zone/models/annonces.dart';
import 'widgets/dialogue_refus.dart';

/// Demande un motif, puis bloque le propriétaire de l'annonce.
Future<void> bloquerProprietaireDeLAnnonce(
  BuildContext context,
  Annonce annonce,
) async {
  final messenger = ScaffoldMessenger.of(context);

  if (annonce.proprietaireId.isEmpty) {
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Propriétaire inconnu : impossible de le bloquer.'),
      ),
    );
    return;
  }

  final nom = annonce.proprietaire.isEmpty
      ? 'ce propriétaire'
      : annonce.proprietaire;

  final motif = await demanderMotif(
    context,
    titre: 'Bloquer $nom',
    explication:
        'Toutes ses annonces en attente ou publiées seront retirées. '
        "Il ne pourra plus publier ni modifier d'annonce.",
    libelleAction: 'Bloquer',
    suggestions: const [
      'Arnaque avérée',
      'Annonces frauduleuses',
      'Contenu inapproprié répété',
      "Usurpation d'identité",
    ],
  );
  if (motif == null) return;

  try {
    await adminRepository
        .bloquerProprietaire(
          proprietaireId: annonce.proprietaireId,
          nom: annonce.proprietaire,
          telephone: annonce.telephone,
          motif: motif,
        )
        .timeout(const Duration(seconds: 30));
    messenger.showSnackBar(
      const SnackBar(content: Text('Propriétaire bloqué.')),
    );
  } on TimeoutException {
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'Connexion lente : le blocage sera appliqué '
          'dès que le réseau reviendra.',
        ),
      ),
    );
  } catch (erreur) {
    debugPrint('Erreur de blocage : $erreur');
    messenger.showSnackBar(
      const SnackBar(content: Text("L'opération a échoué. Réessayez.")),
    );
  }
}
