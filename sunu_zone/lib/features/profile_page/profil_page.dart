import 'package:flutter/material.dart';
import 'package:sunu_zone/core/utils/formatters.dart';
import 'package:sunu_zone/data/depots.dart';
import 'package:sunu_zone/features/home/widgets/invitation_connexion.dart';
import 'package:sunu_zone/features/profile_page/supprimer_compte_page.dart';
import 'package:sunu_zone/models/utilisateur.dart';
import 'changer_mot_de_passe_page.dart';
import 'modifier_profil_page.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  late final Stream<Utilisateur?> _session = authService.changements;

  void _ouvrir(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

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

        return Scaffold(
          appBar: AppBar(title: const Text('Profil')),
          body: utilisateur == null
              ? const InvitationConnexion(
                  titre: 'Connectez-vous à votre compte',
                  message: 'Accédez à votre profil et à vos annonces.',
                )
              : _contenu(context, utilisateur),
        );
      },
    );
  }

  Widget _contenu(BuildContext context, Utilisateur utilisateur) {
    final theme = Theme.of(context);
    final couleurs = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 8),
        Center(
          child: CircleAvatar(
            radius: 44,
            child: Text(
              utilisateur.initiale,
              style: theme.textTheme.headlineMedium,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          utilisateur.nomAffiche,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          utilisateur.aUnTelephone
              ? formaterTelephone(utilisateur.telephone)
              : 'Numéro non renseigné',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: couleurs.onSurfaceVariant,
          ),
        ),
        if (utilisateur.viaGoogle && utilisateur.email != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Connecté avec Google · ${utilisateur.email}',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: couleurs.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: 24),
        if (!utilisateur.aUnTelephone)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: couleurs.tertiaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ajoutez votre numéro',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: couleurs.onTertiaryContainer,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Il est nécessaire pour publier une annonce : '
                  'les chercheurs vous contacteront à ce numéro.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: couleurs.onTertiaryContainer,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () =>
                      _ouvrir(ModifierProfilPage(utilisateur: utilisateur)),
                  child: const Text('Compléter mon profil'),
                ),
              ],
            ),
          ),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: couleurs.outlineVariant),
          ),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Modifier mes informations'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    _ouvrir(ModifierProfilPage(utilisateur: utilisateur)),
              ),
              if (utilisateur.aMotDePasse) ...[
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: const Text('Changer mon mot de passe'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _ouvrir(const ChangerMotDePassePage()),
                ),
              ],
            ],
          ),
        ),
        if (utilisateur.viaGoogle)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'Votre compte est connecté avec Google : le mot de passe '
              'se gère dans votre compte Google.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: couleurs.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: () => authService.seDeconnecter(),
          icon: const Icon(Icons.logout),
          label: const Text('Se déconnecter'),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () =>
              _ouvrir(SupprimerComptePage(utilisateur: utilisateur)),
          icon: const Icon(Icons.delete_forever_outlined),
          label: const Text('Supprimer mon compte'),
          style: TextButton.styleFrom(foregroundColor: couleurs.error),
        ),
      ],
    );
  }
}
