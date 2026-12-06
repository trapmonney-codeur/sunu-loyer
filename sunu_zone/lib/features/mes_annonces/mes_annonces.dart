import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sunu_zone/annonce_detail/annonce_detail.dart';
import 'package:sunu_zone/core/constants/contact.dart';
import 'package:sunu_zone/features/home/widgets/annonce_proprietaire_card.dart';
import 'package:sunu_zone/features/home/widgets/etat_vide.dart';
import 'package:sunu_zone/features/home/widgets/invitation_connexion.dart';
import 'package:sunu_zone/features/publier_annonce/publier_annonce_page.dart';
import 'package:sunu_zone/models/annonces.dart';
import 'package:sunu_zone/models/moderation.dart';
import '../../data/depots.dart';
import '../../models/utilisateur.dart';

class MesAnnoncesPage extends StatefulWidget {
  const MesAnnoncesPage({super.key});

  @override
  State<MesAnnoncesPage> createState() => _MesAnnoncesPageState();
}

class _MesAnnoncesPageState extends State<MesAnnoncesPage> {
  late final Stream<Utilisateur?> _session = authService.changements;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Utilisateur?>(
      stream: _session,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final utilisateur = snapshot.data;
        if (utilisateur == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Mes annonces')),
            body: const InvitationConnexion(
              titre: 'Connectez-vous pour gérer vos annonces',
              message:
                  'Un compte est nécessaire pour publier '
                  'et suivre vos annonces.',
            ),
          );
        }

        return _MesAnnoncesConnecte(
          key: ValueKey(utilisateur.id),
          utilisateur: utilisateur,
        );
      },
    );
  }
}

class _MesAnnoncesConnecte extends StatefulWidget {
  const _MesAnnoncesConnecte({super.key, required this.utilisateur});

  final Utilisateur utilisateur;

  @override
  State<_MesAnnoncesConnecte> createState() => _MesAnnoncesConnecteState();
}

class _MesAnnoncesConnecteState extends State<_MesAnnoncesConnecte> {
  late final Stream<ProprietaireBloque?> _blocage = moderationRepository
      .blocageDe(widget.utilisateur.id);
  late final Stream<List<Annonce>> _flux = annonceRepository
      .annoncesDuProprietaire(widget.utilisateur.id);

  void _ouvrir(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  /// Exécute une opération sur Firestore et informe l'utilisateur du résultat.
  Future<void> _executer(
    Future<void> Function() action,
    String messageSucces,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action().timeout(const Duration(seconds: 15));
      messenger.showSnackBar(SnackBar(content: Text(messageSucces)));
    } on TimeoutException {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Connexion lente : le changement sera appliqué '
            'dès que le réseau reviendra.',
          ),
        ),
      );
    } catch (erreur) {
      debugPrint('Erreur : $erreur');
      messenger.showSnackBar(
        const SnackBar(content: Text("L'opération a échoué. Réessayez.")),
      );
    }
  }

  Future<void> _supprimer(Annonce annonce) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer cette annonce ?'),
        content: Text(
          '« ${annonce.descriptionCourte} · ${annonce.quartier} » '
          'sera supprimée définitivement.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirme != true || !mounted) return;
    await _executer(
      () => annonceRepository.supprimer(annonce.id),
      'Annonce supprimée.',
    );
  }

  void _surAction(
    Annonce annonce,
    ActionAnnonce action, {
    required bool bloque,
  }) {
    // Un compte bloqué ne peut que supprimer ses annonces.
    if (bloque && action != ActionAnnonce.supprimer) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Votre compte est suspendu : vous ne pouvez plus '
            'modifier vos annonces.',
          ),
        ),
      );
      return;
    }

    switch (action) {
      case ActionAnnonce.modifier:
        _ouvrir(PublierAnnoncePage(annonceAModifier: annonce));
      case ActionAnnonce.marquerLouee:
        _executer(
          () =>
              annonceRepository.changerStatut(annonce.id, StatutAnnonce.louee),
          'Annonce marquée comme louée.',
        );
      case ActionAnnonce.remettreEnLigne:
        _executer(
          () => annonceRepository.changerStatut(
            annonce.id,
            StatutAnnonce.publiee,
          ),
          'Annonce remise en ligne.',
        );
      case ActionAnnonce.supprimer:
        _supprimer(annonce);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ProprietaireBloque?>(
      stream: _blocage,
      builder: (context, snapshotBlocage) {
        final blocage = snapshotBlocage.data;

        return Scaffold(
          appBar: AppBar(title: const Text('Mes annonces')),
          floatingActionButton: blocage != null
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _ouvrir(const PublierAnnoncePage()),
                  icon: const Icon(Icons.add),
                  label: const Text('Publier'),
                ),
          body: Column(
            children: [
              if (blocage != null) _BandeauSuspension(motif: blocage.motif),
              Expanded(
                child: StreamBuilder<List<Annonce>>(
                  stream: _flux,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      debugPrint('Erreur Firestore : ${snapshot.error}');
                      return const EtatVide(
                        icone: Icons.cloud_off_outlined,
                        titre: 'Impossible de charger vos annonces',
                        message:
                            'Vérifiez votre connexion, '
                            'puis réessayez plus tard.',
                      );
                    }

                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final annonces = snapshot.data!;
                    if (annonces.isEmpty) {
                      return const EtatVide(
                        icone: Icons.add_home_work_outlined,
                        titre: "Vous n'avez pas encore d'annonce",
                        message: 'Touchez « Publier » pour créer la première.',
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                      itemCount: annonces.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final annonce = annonces[index];
                        return AnnonceProprietaireCard(
                          annonce: annonce,
                          onOuvrir: () =>
                              _ouvrir(AnnonceDetailPage(annonce: annonce)),
                          onAction: (action) => _surAction(
                            annonce,
                            action,
                            bloque: blocage != null,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Bandeau affiché au propriétaire dont le compte a été bloqué.
class _BandeauSuspension extends StatelessWidget {
  const _BandeauSuspension({required this.motif});

  final String motif;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final couleurs = theme.colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: couleurs.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.block, color: couleurs.onErrorContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Votre compte est suspendu',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: couleurs.onErrorContainer,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Motif : $motif',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: couleurs.onErrorContainer,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Vous ne pouvez plus publier ni modifier d'annonce. "
                  "Pour contester cette décision, contactez l'administration : "
                  '$contactAdministration.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: couleurs.onErrorContainer,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
