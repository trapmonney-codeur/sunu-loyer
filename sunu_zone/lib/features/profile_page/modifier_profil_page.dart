import 'dart:async';
import 'supprimer_compte_page.dart';
import 'package:flutter/material.dart';
import 'package:sunu_zone/core/utils/formatters.dart';
import 'package:sunu_zone/core/utils/validators.dart';
import 'package:sunu_zone/data/auth_service.dart';
import 'package:sunu_zone/data/depots.dart';
import 'package:sunu_zone/features/home/widgets/bouton_chargement.dart';
import 'package:sunu_zone/features/home/widgets/champ_telephone.dart';
import 'package:sunu_zone/models/utilisateur.dart';

class ModifierProfilPage extends StatefulWidget {
  const ModifierProfilPage({super.key, required this.utilisateur});

  final Utilisateur utilisateur;

  @override
  State<ModifierProfilPage> createState() => _ModifierProfilPageState();
}

class _ModifierProfilPageState extends State<ModifierProfilPage> {
  final _formKey = GlobalKey<FormState>();
  late final _nomController = TextEditingController(
    text: widget.utilisateur.nom,
  );
  final _telephoneController = TextEditingController();

  AutovalidateMode _modeValidation = AutovalidateMode.disabled;
  bool _enChargement = false;

  @override
  void dispose() {
    _nomController.dispose();
    _telephoneController.dispose();
    super.dispose();
  }

  String _texteErreur(Object erreur) {
    if (erreur is AuthException) return erreur.message;
    if (erreur is TimeoutException) return 'Connexion lente. Réessayez.';
    return 'Une erreur est survenue. Réessayez.';
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) {
      setState(() => _modeValidation = AutovalidateMode.onUserInteraction);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _enChargement = true);

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final utilisateur = widget.utilisateur;
    final nouveauNom = _nomController.text.trim();
    final telephone = utilisateur.aUnTelephone
        ? null
        : normaliserTelephone(_telephoneController.text);

    var message = 'Profil enregistré.';

    try {
      await authService
          .mettreAJourProfil(nom: nouveauNom, telephone: telephone)
          .timeout(const Duration(seconds: 15));
    } catch (erreur) {
      if (!mounted) return;
      setState(() => _enChargement = false);
      messenger.showSnackBar(SnackBar(content: Text(_texteErreur(erreur))));
      return;
    }

    // Le nom est copié dans chaque annonce : on les met à jour aussi.
    if (nouveauNom != utilisateur.nom) {
      try {
        await annonceRepository
            .mettreAJourNomProprietaire(utilisateur.id, nouveauNom)
            .timeout(const Duration(seconds: 20));
      } catch (erreur) {
        debugPrint('Mise à jour du nom sur les annonces : $erreur');
        message =
            'Profil enregistré, mais vos annonces n\'ont pas '
            'toutes été mises à jour.';
      }
    }

    if (!mounted) return;
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final utilisateur = widget.utilisateur;

    return Scaffold(
      appBar: AppBar(title: const Text('Mes informations')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            autovalidateMode: _modeValidation,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nomController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nom complet',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                  validator: validerNom,
                ),
                const SizedBox(height: 16),
                if (utilisateur.aUnTelephone)
                  TextFormField(
                    initialValue: formaterTelephone(utilisateur.telephone),
                    enabled: false,
                    decoration: InputDecoration(
                      labelText: 'Téléphone',
                      prefixIcon: const Icon(Icons.phone_outlined),
                      helperText: utilisateur.aMotDePasse
                          ? 'Ce numéro est votre identifiant de connexion. '
                                'Pour le changer, contactez l\'administration.'
                          : 'Pour le changer, contactez l\'administration.',
                      helperMaxLines: 3,
                      border: const OutlineInputBorder(),
                    ),
                  )
                else ...[
                  ChampTelephone(
                    controller: _telephoneController,
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Obligatoire pour publier une annonce. Une fois '
                    'enregistré, il ne pourra plus être modifié ici.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (utilisateur.viaGoogle && utilisateur.email != null) ...[
                  const SizedBox(height: 16),
                  TextFormField(
                    initialValue: utilisateur.email,
                    enabled: false,
                    decoration: const InputDecoration(
                      labelText: 'Adresse Google',
                      prefixIcon: Icon(Icons.alternate_email),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                BoutonChargement(
                  texte: 'Enregistrer',
                  enChargement: _enChargement,
                  onPressed: _enregistrer,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
