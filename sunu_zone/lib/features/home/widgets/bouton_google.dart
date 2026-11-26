import 'package:flutter/material.dart';
import 'package:sunu_zone/data/auth_service.dart';
import 'package:sunu_zone/data/depots.dart';

/// Séparateur « ou » entre le formulaire et le bouton Google.
class SeparateurOu extends StatelessWidget {
  const SeparateurOu({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'ou',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}

class BoutonGoogle extends StatefulWidget {
  const BoutonGoogle({super.key});

  @override
  State<BoutonGoogle> createState() => _BoutonGoogleState();
}

class _BoutonGoogleState extends State<BoutonGoogle> {
  bool _enChargement = false;

  Future<void> _connecter() async {
    setState(() => _enChargement = true);

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      final connecte = await authService.connecterAvecGoogle();
      if (!connecte) {
        // Fenêtre fermée par l'utilisateur : ce n'est pas une erreur.
        if (mounted) setState(() => _enChargement = false);
        return;
      }
    } catch (erreur) {
      if (!mounted) return;
      setState(() => _enChargement = false);
      final message = erreur is AuthException
          ? erreur.message
          : 'La connexion Google a échoué. Réessayez.';
      messenger.showSnackBar(SnackBar(content: Text(message)));
      return;
    }

    if (!mounted) return;
    navigator.popUntil((route) => route.isFirst);
    messenger.showSnackBar(const SnackBar(content: Text('Connexion réussie')));
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        onPressed: _enChargement ? null : _connecter,
        icon: _enChargement
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            : const Icon(Icons.g_mobiledata, size: 32),
        label: const Text('Continuer avec Google'),
      ),
    );
  }
}
