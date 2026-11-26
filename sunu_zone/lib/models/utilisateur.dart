class Utilisateur {
  const Utilisateur({
    required this.id,
    required this.nom,
    required this.telephone,
    this.email,
    this.aMotDePasse = false,
    this.viaGoogle = false,
  });

  final String id;
  final String nom;

  /// Chiffres uniquement, indicatif inclus (ex. 221771234567).
  /// Vide tant qu'un compte Google n'a pas renseigné son numéro.
  final String telephone;

  /// Adresse Google réelle. Null pour un compte créé avec un numéro.
  final String? email;

  /// Compte créé avec un numéro et un mot de passe.
  final bool aMotDePasse;

  /// Compte connecté avec Google.
  final bool viaGoogle;

  bool get aUnTelephone => telephone.isNotEmpty;

  String get nomAffiche => nom.isEmpty ? 'Propriétaire' : nom;

  String get initiale => nomAffiche[0].toUpperCase();
}
