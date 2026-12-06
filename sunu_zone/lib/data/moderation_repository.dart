import 'package:sunu_zone/models/moderation.dart';

abstract class ModerationRepository {
  /// Enregistre un signalement. Échoue si l'utilisateur a déjà signalé l'annonce.
  Future<void> signaler(Signalement signalement);

  /// Le blocage d'un utilisateur, ou null s'il n'est pas bloqué.
  Stream<ProprietaireBloque?> blocageDe(String utilisateurId);
}
