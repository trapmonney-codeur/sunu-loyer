import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sunu_zone/core/utils/validators.dart';
import 'package:sunu_zone/data/auth_service.dart';
import 'package:sunu_zone/data/depots.dart';
import 'package:sunu_zone/features/home/widgets/champ_password.dart';
import 'package:sunu_zone/models/utilisateur.dart';

class SupprimerComptePage extends StatefulWidget {
  const SupprimerComptePage({super.key, required this.utilisateur});

  final Utilisateur utilisateur;

  @override
  State<SupprimerComptePage> createState() => _SupprimerComptePageState();
}

class _SupprimerComptePageState extends State<SupprimerComptePage> {
  final _formKey = GlobalKey<FormState>();
  final _motDePasseController = TextEditingController();

  bool _confirme = false;
  bool _erreurConfirmation = false;
  bool _enChargement = false;

  /// null tant que la vérification n'est pas terminée.
  bool? _estAdmin;

  /// Étape en cours, affichée sous le bouton pendant la suppression.
  String? _etape;

  @override
  void initState() {
    super.initState();
    _verifierAdministrateur();
  }

  @override
  void dispose() {
    _motDePasseController.dispose();
    super.dispose();
  }

  /// Vérifiée dès l'ouverture : la confirmation Google ne doit pas être
  /// précédée d'une attente, sinon le navigateur peut bloquer sa fenêtre.
  Future<void> _verifierAdministrateur() async {
    bool estAdmin;
    try {
      estAdmin = await adminRepository
          .estAdministrateur(widget.utilisateur.id)
          .first
          .timeout(const Duration(seconds: 10));
    } catch (erreur) {
      debugPrint('Vérification administrateur : $erreur');
      estAdmin = false;
    }
    if (mounted) setState(() => _estAdmin = estAdmin);
  }

  String _texteErreur(Object erreur) {
    if (erreur is AuthException) return erreur.message;
    if (erreur is TimeoutException) {
      return 'Connexion lente : la suppression est peut-être incomplète. '
          'Réessayez.';
    }
    return 'Une erreur est survenue. Réessayez.';
  }

  Future<void> _supprimer() async {
    final formulaireValide = _formKey.currentState!.validate();
    if (!_confirme) setState(() => _erreurConfirmation = true);
    if (!formulaireValide || !_confirme) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _enChargement = true;
      _etape = 'Vérification de votre identité…';
    });

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final utilisateur = widget.utilisateur;

    try {
      // 1. Confirmer l'identité, tout de suite après le clic.
      await authService.reauthentifier(motDePasse: _motDePasseController.text);

      // 2. Supprimer toutes les annonces.
      if (mounted) setState(() => _etape = 'Suppression de vos annonces…');
      await annonceRepository
          .supprimerAnnoncesDuProprietaire(utilisateur.id)
          .timeout(const Duration(seconds: 60));

      // 3. Supprimer le profil, puis le compte.
      if (mounted) setState(() => _etape = 'Suppression du compte…');
      await authService.supprimerCompte().timeout(const Duration(seconds: 30));
    } catch (erreur) {
      debugPrint('Suppression du compte : $erreur');
      if (!mounted) return;
      setState(() {
        _enChargement = false;
        _etape = null;
      });
      messenger.showSnackBar(SnackBar(content: Text(_texteErreur(erreur))));
      return;
    }

    if (!mounted) return;
    navigator.popUntil((route) => route.isFirst);
    messenger.showSnackBar(
      const SnackBar(content: Text('Votre compte a été supprimé.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final couleurs = theme.colorScheme;
    final utilisateur = widget.utilisateur;
    final bloqueParAdmin = _estAdmin == true;

    return Scaffold(
      appBar: AppBar(title: const Text('Supprimer mon compte')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: couleurs.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: couleurs.onErrorContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Cette action est définitive. Vos données ne '
                          'pourront pas être récupérées.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: couleurs.onErrorContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Sera supprimé',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                const _Puce('Votre profil (nom, numéro enregistré)'),
                const _Puce(
                  'Toutes vos annonces : publiées, en attente, refusées '
                  'et louées',
                ),
                const _Puce('Votre accès au compte'),
                const SizedBox(height: 16),
                Text(
                  'Ne peut pas être supprimé automatiquement',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                const _Puce(
                  'Les signalements que vous avez envoyés, visibles '
                  'uniquement des administrateurs',
                ),
                const _Puce(
                  'Une éventuelle décision de modération vous concernant',
                ),
                const SizedBox(height: 24),
                if (bloqueParAdmin) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: couleurs.tertiaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Ce compte est administrateur : il ne peut pas être '
                      'supprimé depuis l\'application. Retirez-le d\'abord '
                      'de la liste des administrateurs dans la console.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: couleurs.onTertiaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
                if (utilisateur.aMotDePasse)
                  ChampMotDePasse(
                    controller: _motDePasseController,
                    label: 'Mot de passe actuel',
                    validator: validerMotDePasseSaisi,
                    textInputAction: TextInputAction.done,
                    onSubmitted: _supprimer,
                  )
                else
                  Text(
                    'Une fenêtre Google s\'ouvrira pour confirmer '
                    'votre identité.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: couleurs.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _confirme,
                  onChanged: _enChargement
                      ? null
                      : (valeur) => setState(() {
                          _confirme = valeur ?? false;
                          if (_confirme) _erreurConfirmation = false;
                        }),
                  title: const Text(
                    'Je comprends que cette action est définitive',
                  ),
                ),
                if (_erreurConfirmation && !_confirme)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      'Cochez la case pour continuer.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: couleurs.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: (_enChargement || _estAdmin != false)
                        ? null
                        : _supprimer,
                    style: FilledButton.styleFrom(
                      backgroundColor: couleurs.error,
                      foregroundColor: couleurs.onError,
                    ),
                    child: _enChargement
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : const Text('Supprimer définitivement mon compte'),
                  ),
                ),
                if (_etape != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _etape!,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: couleurs.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Une ligne de liste à puce.
class _Puce extends StatelessWidget {
  const _Puce(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6, right: 8),
            child: Icon(Icons.circle, size: 6),
          ),
          Expanded(child: Text(texte)),
        ],
      ),
    );
  }
}
