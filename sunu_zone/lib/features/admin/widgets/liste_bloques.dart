import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sunu_zone/core/utils/formatters.dart';
import 'package:sunu_zone/data/depots.dart';
import 'package:sunu_zone/features/home/widgets/etat_vide.dart';
import 'package:sunu_zone/models/moderation.dart';

class ListeBloques extends StatefulWidget {
  const ListeBloques({super.key});

  @override
  State<ListeBloques> createState() => _ListeBloquesState();
}

class _ListeBloquesState extends State<ListeBloques> {
  late final Stream<List<ProprietaireBloque>> _flux = adminRepository
      .proprietairesBloques();

  Future<void> _debloquer(ProprietaireBloque bloque) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Débloquer ce propriétaire ?'),
        content: const Text(
          'Il pourra de nouveau publier. Ses annonces retirées restent '
          'refusées : il devra les corriger puis les soumettre de nouveau.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Débloquer'),
          ),
        ],
      ),
    );
    if (confirme != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await adminRepository
          .debloquer(bloque.id)
          .timeout(const Duration(seconds: 15));
      messenger.showSnackBar(
        const SnackBar(content: Text('Propriétaire débloqué.')),
      );
    } on TimeoutException {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Connexion lente : le déblocage sera appliqué bientôt.',
          ),
        ),
      );
    } catch (erreur) {
      debugPrint('Déblocage : $erreur');
      messenger.showSnackBar(
        const SnackBar(content: Text("L'opération a échoué. Réessayez.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final couleurs = theme.colorScheme;

    return StreamBuilder<List<ProprietaireBloque>>(
      stream: _flux,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint('Erreur Firestore : ${snapshot.error}');
          return const EtatVide(
            icone: Icons.cloud_off_outlined,
            titre: 'Impossible de charger la liste',
            message: 'Vérifiez votre connexion, puis réessayez plus tard.',
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final bloques = snapshot.data!;
        if (bloques.isEmpty) {
          return const EtatVide(
            icone: Icons.person_off_outlined,
            titre: 'Aucun propriétaire bloqué',
            message: 'Les propriétaires que vous bloquez apparaîtront ici.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: bloques.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final bloque = bloques[index];
            final date = bloque.dateBlocage;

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
                    Text(
                      bloque.nom.isEmpty ? 'Propriétaire' : bloque.nom,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (bloque.telephone.isNotEmpty)
                      Text(formaterTelephone(bloque.telephone)),
                    const SizedBox(height: 8),
                    Text(
                      'Motif : ${bloque.motif}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: couleurs.error,
                      ),
                    ),
                    if (date != null)
                      Text(
                        'Bloqué le ${formaterDate(date)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: couleurs.onSurfaceVariant,
                        ),
                      ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => _debloquer(bloque),
                      child: const Text('Débloquer'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
