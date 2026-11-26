import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sunu_zone/core/utils/validators.dart';
import 'package:sunu_zone/data/auth_service.dart';
import 'package:sunu_zone/data/depots.dart';
import 'package:sunu_zone/features/home/widgets/bouton_chargement.dart';
import 'package:sunu_zone/features/home/widgets/champ_password.dart';

class ChangerMotDePassePage extends StatefulWidget {
  const ChangerMotDePassePage({super.key});

  @override
  State<ChangerMotDePassePage> createState() => _ChangerMotDePassePageState();
}

class _ChangerMotDePassePageState extends State<ChangerMotDePassePage> {
  final _formKey = GlobalKey<FormState>();
  final _actuelController = TextEditingController();
  final _nouveauController = TextEditingController();
  final _confirmationController = TextEditingController();

  AutovalidateMode _modeValidation = AutovalidateMode.disabled;
  bool _enChargement = false;

  @override
  void dispose() {
    _actuelController.dispose();
    _nouveauController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  String? _validerNouveau(String? valeur) {
    final erreur = validerMotDePasse(valeur);
    if (erreur != null) return erreur;
    if (valeur == _actuelController.text) {
      return 'Choisissez un mot de passe différent de l\'actuel';
    }
    return null;
  }

  Future<void> _changer() async {
    if (!_formKey.currentState!.validate()) {
      setState(() => _modeValidation = AutovalidateMode.onUserInteraction);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _enChargement = true);

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      await authService
          .changerMotDePasse(
            motDePasseActuel: _actuelController.text,
            nouveauMotDePasse: _nouveauController.text,
          )
          .timeout(const Duration(seconds: 15));
    } catch (erreur) {
      if (!mounted) return;
      setState(() => _enChargement = false);
      final message = erreur is AuthException
          ? erreur.message
          : (erreur is TimeoutException
                ? 'Connexion lente. Réessayez.'
                : 'Une erreur est survenue. Réessayez.');
      messenger.showSnackBar(SnackBar(content: Text(message)));
      return;
    }

    if (!mounted) return;
    navigator.pop();
    messenger.showSnackBar(
      const SnackBar(content: Text('Mot de passe modifié.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Changer mon mot de passe')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            autovalidateMode: _modeValidation,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Gardez votre mot de passe précieusement : il n\'existe '
                  'pas encore de récupération par SMS ou par e-mail.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                ChampMotDePasse(
                  controller: _actuelController,
                  label: 'Mot de passe actuel',
                  validator: validerMotDePasseSaisi,
                ),
                const SizedBox(height: 16),
                ChampMotDePasse(
                  controller: _nouveauController,
                  label: 'Nouveau mot de passe',
                  validator: _validerNouveau,
                ),
                const SizedBox(height: 16),
                ChampMotDePasse(
                  controller: _confirmationController,
                  label: 'Confirmer le nouveau mot de passe',
                  validator: (valeur) =>
                      validerConfirmation(valeur, _nouveauController.text),
                  textInputAction: TextInputAction.done,
                  onSubmitted: _changer,
                ),
                const SizedBox(height: 24),
                BoutonChargement(
                  texte: 'Changer le mot de passe',
                  enChargement: _enChargement,
                  onPressed: _changer,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
