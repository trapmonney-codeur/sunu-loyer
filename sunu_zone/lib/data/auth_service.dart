import 'package:sunu_zone/models/utilisateur.dart';

abstract class AuthService {
  /// L'utilisateur connecté à cet instant, ou null.
  Utilisateur? get utilisateurCourant;

  /// Émet une valeur à chaque connexion, déconnexion ou changement de profil.
  Stream<Utilisateur?> get changements;

  Future<void> seConnecter({
    required String telephone,
    required String motDePasse,
  });

  Future<void> creerCompte({
    required String nom,
    required String telephone,
    required String motDePasse,
  });

  /// Renvoie false si l'utilisateur a fermé la fenêtre Google sans choisir.
  Future<bool> connecterAvecGoogle();

  /// Réservé aux comptes « numéro + mot de passe ».
  Future<void> changerMotDePasse({
    required String motDePasseActuel,
    required String nouveauMotDePasse,
  });

  /// Met à jour le nom. Le numéro n'est pris en compte que s'il n'a jamais
  /// été renseigné (compte Google).
  Future<void> mettreAJourProfil({required String nom, String? telephone});

  Future<void> seDeconnecter();

  /// Prouve à nouveau l'identité avant une opération sensible : mot de passe
  /// pour un compte « numéro », fenêtre Google pour un compte Google.
  Future<void> reauthentifier({String? motDePasse});

  /// Supprime le profil puis le compte. À appeler après [reauthentifier].
  Future<void> supprimerCompte();
}

/// Erreur d'authentification avec un message prêt à afficher.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
