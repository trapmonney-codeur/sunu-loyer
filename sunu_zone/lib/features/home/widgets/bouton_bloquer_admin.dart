import 'package:flutter/material.dart';
import 'package:sunu_zone/data/depots.dart';
import 'package:sunu_zone/features/admin/actions_moderation.dart';
import 'package:sunu_zone/models/annonces.dart';

/// Icône « Bloquer le propriétaire », visible uniquement pour un administrateur.
class BoutonBloquerAdmin extends StatefulWidget {
  const BoutonBloquerAdmin({super.key, required this.annonce});

  final Annonce annonce;

  @override
  State<BoutonBloquerAdmin> createState() => _BoutonBloquerAdminState();
}

class _BoutonBloquerAdminState extends State<BoutonBloquerAdmin> {
  late final Stream<bool> _estAdmin = _creerFlux();

  Stream<bool> _creerFlux() {
    final utilisateur = authService.utilisateurCourant;
    if (utilisateur == null) return Stream.value(false);
    return adminRepository.estAdministrateur(utilisateur.id);
  }

  @override
  Widget build(BuildContext context) {
    // On ne se bloque pas soi-même.
    final utilisateur = authService.utilisateurCourant;
    if (utilisateur != null &&
        utilisateur.id == widget.annonce.proprietaireId) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<bool>(
      stream: _estAdmin,
      builder: (context, snapshot) {
        // Au moindre doute (chargement, erreur), le bouton reste caché.
        if (snapshot.data != true) return const SizedBox.shrink();

        return IconButton.filledTonal(
          tooltip: 'Bloquer le propriétaire',
          onPressed: () =>
              bloquerProprietaireDeLAnnonce(context, widget.annonce),
          icon: const Icon(Icons.block),
          style: IconButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      },
    );
  }
}
