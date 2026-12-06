import 'package:sunu_zone/models/annonces.dart';
import 'package:sunu_zone/models/moderation.dart';

abstract class AdminRepository {
  /// Vrai si cet utilisateur figure dans la liste des administrateurs.
  Stream<bool> estAdministrateur(String utilisateurId);

  /// Annonces à valider, les plus anciennes d'abord.
  Stream<List<Annonce>> annoncesEnAttente();

  /// Publie l'annonce et efface un éventuel ancien motif de refus.
  Future<void> valider(String annonceId);

  /// Refuse l'annonce avec un motif visible par le propriétaire.
  Future<void> refuser(String annonceId, String motif);

  /// Signalements non traités, les plus anciens d'abord.
  Stream<List<Signalement>> signalementsOuverts();

  /// Classe un signalement sans donner suite.
  Future<void> classerSignalement(String signalementId);

  /// Retire l'annonce (statut « refusée ») et clôt ses signalements ouverts.
  Future<void> retirerAnnonce({
    required String annonceId,
    required String motif,
  });

  /// Bloque le propriétaire, retire ses annonces actives et clôt ses signalements.
  Future<void> bloquerProprietaire({
    required String proprietaireId,
    required String nom,
    required String telephone,
    required String motif,
  });

  Stream<List<ProprietaireBloque>> proprietairesBloques();

  Future<void> debloquer(String utilisateurId);

  /// Annonces en attente + signalements ouverts : le nombre de la pastille.
  Stream<int> nombreATraiter();
}
