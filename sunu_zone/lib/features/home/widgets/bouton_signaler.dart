import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sunu_zone/data/depots.dart';
import 'package:sunu_zone/models/annonces.dart';
import 'package:sunu_zone/models/moderation.dart';

class BoutonSignaler extends StatelessWidget {
  const BoutonSignaler({super.key, required this.annonce});

  final Annonce annonce;

  Future<void> _signaler(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final utilisateur = authService.utilisateurCourant;

    if (utilisateur == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Connectez-vous pour signaler une annonce.'),
        ),
      );
      return;
    }

    final reponse = await showDialog<(MotifSignalement, String)>(
      context: context,
      builder: (_) => const _DialogueSignalement(),
    );
    if (reponse == null) return;

    final (motif, details) = reponse;
    final signalement = Signalement(
      id: Signalement.identifiantPour(annonce.id, utilisateur.id),
      annonceId: annonce.id,
      proprietaireId: annonce.proprietaireId,
      signalePar: utilisateur.id,
      motif: motif,
      details: details,
      annonceResume:
          '${annonce.descriptionCourte} · ${annonce.quartier} · '
          '${annonce.prixAffiche}',
    );

    try {
      await moderationRepository
          .signaler(signalement)
          .timeout(const Duration(seconds: 15));
      messenger.showSnackBar(
        const SnackBar(
          content: Text("Merci, votre signalement a été transmis à l'équipe."),
        ),
      );
    } on TimeoutException {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Connexion lente : votre signalement sera envoyé '
            'dès que le réseau reviendra.',
          ),
        ),
      );
    } catch (erreur) {
      debugPrint('Erreur de signalement : $erreur');
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            "Impossible d'envoyer le signalement. "
            'Vous avez peut-être déjà signalé cette annonce.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // L'auteur d'une annonce ne la signale pas.
    final utilisateur = authService.utilisateurCourant;
    if (utilisateur != null && utilisateur.id == annonce.proprietaireId) {
      return const SizedBox.shrink();
    }

    return IconButton.filledTonal(
      tooltip: 'Signaler cette annonce',
      onPressed: () => _signaler(context),
      icon: const Icon(Icons.flag_outlined),
    );
  }
}

class _DialogueSignalement extends StatefulWidget {
  const _DialogueSignalement();

  @override
  State<_DialogueSignalement> createState() => _DialogueSignalementState();
}

class _DialogueSignalementState extends State<_DialogueSignalement> {
  MotifSignalement? _motif;
  final _detailsController = TextEditingController();

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motif = _motif;

    return AlertDialog(
      title: const Text('Signaler cette annonce'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pourquoi signalez-vous cette annonce ?'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: MotifSignalement.values
                  .map(
                    (valeur) => ChoiceChip(
                      label: Text(valeur.libelle),
                      selected: motif == valeur,
                      onSelected: (_) => setState(() => _motif = valeur),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _detailsController,
              minLines: 2,
              maxLines: 4,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Précisions (facultatif)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: motif == null
              ? null
              : () => Navigator.of(
                  context,
                ).pop((motif, _detailsController.text.trim())),
          child: const Text('Envoyer'),
        ),
      ],
    );
  }
}
