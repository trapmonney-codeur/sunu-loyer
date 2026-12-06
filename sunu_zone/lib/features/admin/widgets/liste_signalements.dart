import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sunu_zone/annonce_detail/annonce_detail.dart';
import 'package:sunu_zone/core/utils/formatters.dart';
import 'package:sunu_zone/data/depots.dart';
import 'package:sunu_zone/features/home/widgets/etat_vide.dart';
import 'package:sunu_zone/models/moderation.dart';
import 'dialogue_refus.dart';

class ListeSignalements extends StatefulWidget {
  const ListeSignalements({super.key});

  @override
  State<ListeSignalements> createState() => _ListeSignalementsState();
}

class _ListeSignalementsState extends State<ListeSignalements> {
  late final Stream<List<Signalement>> _flux = adminRepository
      .signalementsOuverts();

  Future<void> _executer(
    Future<void> Function() action,
    String messageSucces,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action().timeout(const Duration(seconds: 30));
      messenger.showSnackBar(SnackBar(content: Text(messageSucces)));
    } on TimeoutException {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Connexion lente : la décision sera enregistrée '
            'dès que le réseau reviendra.',
          ),
        ),
      );
    } catch (erreur) {
      debugPrint('Erreur de modération : $erreur');
      messenger.showSnackBar(
        const SnackBar(content: Text("L'opération a échoué. Réessayez.")),
      );
    }
  }

  Future<void> _voirAnnonce(Signalement signalement) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      final annonce = await annonceRepository.annonce(signalement.annonceId);
      if (annonce == null) {
        messenger.showSnackBar(
          const SnackBar(content: Text("Cette annonce n'existe plus.")),
        );
        return;
      }
      if (!mounted) return;
      navigator.push(
        MaterialPageRoute(builder: (_) => AnnonceDetailPage(annonce: annonce)),
      );
    } catch (erreur) {
      debugPrint('Lecture de l\'annonce : $erreur');
      messenger.showSnackBar(
        const SnackBar(content: Text("Impossible d'ouvrir l'annonce.")),
      );
    }
  }

  Future<void> _classer(Signalement signalement) {
    return _executer(
      () => adminRepository.classerSignalement(signalement.id),
      'Signalement classé sans suite.',
    );
  }

  Future<void> _retirer(Signalement signalement) async {
    final motif = await demanderMotif(
      context,
      titre: "Retirer l'annonce",
      explication:
          "L'annonce disparaît de la liste publique. Le propriétaire "
          'verra ce motif et pourra la corriger.',
      libelleAction: 'Retirer',
      suggestions: const [
        'Annonce frauduleuse',
        'Informations fausses',
        'Contenu inapproprié',
        'Logement déjà loué',
      ],
    );
    if (motif == null || !mounted) return;

    await _executer(
      () => adminRepository.retirerAnnonce(
        annonceId: signalement.annonceId,
        motif: motif,
      ),
      'Annonce retirée.',
    );
  }

  Future<void> _bloquer(Signalement signalement) async {
    final motif = await demanderMotif(
      context,
      titre: 'Bloquer le propriétaire',
      explication:
          'Toutes ses annonces en attente ou publiées seront '
          'retirées. Il ne pourra plus publier ni modifier d\'annonce.',
      libelleAction: 'Bloquer',
      suggestions: const [
        'Arnaque avérée',
        'Annonces frauduleuses',
        'Contenu inapproprié répété',
        'Usurpation d\'identité',
      ],
    );
    if (motif == null || !mounted) return;

    await _executer(() async {
      final annonce = await annonceRepository.annonce(signalement.annonceId);
      await adminRepository.bloquerProprietaire(
        proprietaireId: signalement.proprietaireId,
        nom: annonce?.proprietaire ?? '',
        telephone: annonce?.telephone ?? '',
        motif: motif,
      );
    }, 'Propriétaire bloqué.');
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Signalement>>(
      stream: _flux,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint('Erreur Firestore : ${snapshot.error}');
          return const EtatVide(
            icone: Icons.cloud_off_outlined,
            titre: 'Impossible de charger les signalements',
            message: 'Vérifiez votre connexion, puis réessayez plus tard.',
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final signalements = snapshot.data!;
        if (signalements.isEmpty) {
          return const EtatVide(
            icone: Icons.verified_outlined,
            titre: 'Aucun signalement à traiter',
            message: 'Les signalements des utilisateurs apparaîtront ici.',
          );
        }

        // Nombre de signalements ouverts par annonce.
        final parAnnonce = <String, int>{};
        for (final signalement in signalements) {
          parAnnonce[signalement.annonceId] =
              (parAnnonce[signalement.annonceId] ?? 0) + 1;
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: signalements.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final signalement = signalements[index];
            return _CarteSignalement(
              signalement: signalement,
              nombreSurAnnonce: parAnnonce[signalement.annonceId] ?? 1,
              onVoir: () => _voirAnnonce(signalement),
              onClasser: () => _classer(signalement),
              onRetirer: () => _retirer(signalement),
              onBloquer: () => _bloquer(signalement),
            );
          },
        );
      },
    );
  }
}

class _CarteSignalement extends StatelessWidget {
  const _CarteSignalement({
    required this.signalement,
    required this.nombreSurAnnonce,
    required this.onVoir,
    required this.onClasser,
    required this.onRetirer,
    required this.onBloquer,
  });

  final Signalement signalement;
  final int nombreSurAnnonce;
  final VoidCallback onVoir;
  final VoidCallback onClasser;
  final VoidCallback onRetirer;
  final VoidCallback onBloquer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final couleurs = theme.colorScheme;
    final date = signalement.dateCreation;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: couleurs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Chip(
                  avatar: Icon(Icons.flag, size: 16, color: couleurs.error),
                  label: Text(signalement.motif.libelle),
                  visualDensity: VisualDensity.compact,
                ),
                const Spacer(),
                if (date != null)
                  Text(
                    formaterDate(date),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: couleurs.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              signalement.annonceResume,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (signalement.details.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '« ${signalement.details} »',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            if (nombreSurAnnonce > 1) ...[
              const SizedBox(height: 8),
              Text(
                '$nombreSurAnnonce signalements pour cette annonce',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: couleurs.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                TextButton.icon(
                  onPressed: onVoir,
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: const Text("Voir l'annonce"),
                ),
                OutlinedButton(
                  onPressed: onClasser,
                  child: const Text('Classer sans suite'),
                ),
                FilledButton.tonal(
                  onPressed: onRetirer,
                  child: const Text("Retirer l'annonce"),
                ),
                FilledButton(
                  onPressed: onBloquer,
                  style: FilledButton.styleFrom(
                    backgroundColor: couleurs.error,
                    foregroundColor: couleurs.onError,
                  ),
                  child: const Text('Bloquer le propriétaire'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
