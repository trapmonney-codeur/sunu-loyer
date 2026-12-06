enum MotifSignalement {
  arnaque('Arnaque ou fraude'),
  infosFausses('Informations fausses ou trompeuses'),
  inapproprie('Contenu inapproprié'),
  dejaLouee('Logement déjà loué'),
  autre('Autre motif');

  const MotifSignalement(this.libelle);

  final String libelle;

  static MotifSignalement depuisNom(String? nom) {
    return MotifSignalement.values.firstWhere(
      (motif) => motif.name == nom,
      orElse: () => MotifSignalement.autre,
    );
  }
}

enum StatutSignalement {
  ouvert,
  traite,
  classe;

  static StatutSignalement depuisNom(String? nom) {
    return StatutSignalement.values.firstWhere(
      (statut) => statut.name == nom,
      orElse: () => StatutSignalement.ouvert,
    );
  }
}

class Signalement {
  const Signalement({
    required this.id,
    required this.annonceId,
    required this.proprietaireId,
    required this.signalePar,
    required this.motif,
    required this.annonceResume,
    this.details = '',
    this.statut = StatutSignalement.ouvert,
    this.dateCreation,
  });

  final String id;
  final String annonceId;
  final String proprietaireId;
  final String signalePar;
  final MotifSignalement motif;

  /// Résumé de l'annonce au moment du signalement, pour l'afficher à l'admin.
  final String annonceResume;

  final String details;
  final StatutSignalement statut;
  final DateTime? dateCreation;

  /// Identifiant imposé : un seul signalement par utilisateur et par annonce.
  static String identifiantPour(String annonceId, String utilisateurId) {
    return '${annonceId}_$utilisateurId';
  }

  factory Signalement.fromMap(String id, Map<String, dynamic> map) {
    return Signalement(
      id: id,
      annonceId: map['annonceId'] as String? ?? '',
      proprietaireId: map['proprietaireId'] as String? ?? '',
      signalePar: map['signalePar'] as String? ?? '',
      motif: MotifSignalement.depuisNom(map['motif'] as String?),
      annonceResume: map['annonceResume'] as String? ?? '',
      details: map['details'] as String? ?? '',
      statut: StatutSignalement.depuisNom(map['statut'] as String?),
      dateCreation: map['dateCreation'] as DateTime?,
    );
  }

  /// Contenu à enregistrer (la date est posée par le serveur).
  Map<String, dynamic> toMap() {
    return {
      'annonceId': annonceId,
      'proprietaireId': proprietaireId,
      'signalePar': signalePar,
      'motif': motif.name,
      'details': details,
      'annonceResume': annonceResume,
      'statut': statut.name,
    };
  }
}

class ProprietaireBloque {
  const ProprietaireBloque({
    required this.id,
    required this.nom,
    required this.telephone,
    required this.motif,
    this.dateBlocage,
  });

  final String id;
  final String nom;
  final String telephone;
  final String motif;
  final DateTime? dateBlocage;

  factory ProprietaireBloque.fromMap(String id, Map<String, dynamic> map) {
    return ProprietaireBloque(
      id: id,
      nom: map['nom'] as String? ?? '',
      telephone: map['telephone'] as String? ?? '',
      motif: map['motif'] as String? ?? '',
      dateBlocage: map['dateBlocage'] as DateTime?,
    );
  }
}
