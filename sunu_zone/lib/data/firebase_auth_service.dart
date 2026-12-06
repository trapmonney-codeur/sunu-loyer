import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sunu_zone/models/utilisateur.dart';
import 'auth_service.dart';

class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  /// Domaine fictif des comptes « numéro + mot de passe ».
  static const _domaine = 'sunuloyer.invalid';

  /// Dernier utilisateur émis par [changements], profil compris.
  Utilisateur? _courant;

  String _emailDepuis(String telephone) => '$telephone@$_domaine';

  DocumentReference<Map<String, dynamic>> _profil(String utilisateurId) =>
      _firestore.collection('utilisateurs').doc(utilisateurId);

  @override
  Utilisateur? get utilisateurCourant {
    final user = _auth.currentUser;
    if (user == null) return null;

    final courant = _courant;
    if (courant != null && courant.id == user.uid) return courant;
    return _construire(user, null);
  }

  /// Fusionne le compte (Firebase Auth) et le profil (Firestore).
  /// Chaque appel crée son propre flux : il émet l'état actuel dès l'abonnement.
  @override
  Stream<Utilisateur?> get changements {
    late final StreamController<Utilisateur?> controleur;
    StreamSubscription<User?>? abonnementAuth;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
    abonnementProfil;

    void emettre(Utilisateur? utilisateur) {
      _courant = utilisateur;
      if (!controleur.isClosed) controleur.add(utilisateur);
    }

    controleur = StreamController<Utilisateur?>(
      onListen: () {
        abonnementAuth = _auth.userChanges().listen((user) {
          abonnementProfil?.cancel();
          abonnementProfil = null;

          if (user == null) {
            emettre(null);
            return;
          }

          abonnementProfil = _profil(user.uid).snapshots().listen(
            (document) => emettre(_construire(user, document.data())),
            // Profil illisible : on garde les informations du compte.
            onError: (Object erreur) => emettre(_construire(user, null)),
          );
        }, onError: controleur.addError);
      },
      onCancel: () async {
        await abonnementProfil?.cancel();
        await abonnementAuth?.cancel();
      },
    );

    return controleur.stream;
  }

  Utilisateur _construire(User user, Map<String, dynamic>? profil) {
    final fournisseurs = user.providerData.map((info) => info.providerId);
    final aMotDePasse = fournisseurs.contains('password');
    final viaGoogle = fournisseurs.contains('google.com');
    final email = user.email ?? '';

    final nomProfil = profil?['nom'] as String?;
    final nom = (nomProfil != null && nomProfil.trim().isNotEmpty)
        ? nomProfil
        : (user.displayName ?? '');

    // Compte « numéro » : le numéro est dans l'adresse fictive.
    // Compte Google : il vient du profil, s'il a été renseigné.
    final telephone = (aMotDePasse && email.endsWith('@$_domaine'))
        ? email.split('@').first
        : (profil?['telephone'] as String? ?? '');

    return Utilisateur(
      id: user.uid,
      nom: nom,
      telephone: telephone,
      email: viaGoogle ? user.email : null,
      aMotDePasse: aMotDePasse,
      viaGoogle: viaGoogle,
    );
  }

  @override
  Future<void> seConnecter({
    required String telephone,
    required String motDePasse,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: _emailDepuis(telephone),
        password: motDePasse,
      );
    } on FirebaseAuthException catch (erreur) {
      throw AuthException(_message(erreur.code));
    }
  }

  @override
  Future<void> creerCompte({
    required String nom,
    required String telephone,
    required String motDePasse,
  }) async {
    try {
      final identifiants = await _auth.createUserWithEmailAndPassword(
        email: _emailDepuis(telephone),
        password: motDePasse,
      );
      await identifiants.user?.updateDisplayName(nom);
    } on FirebaseAuthException catch (erreur) {
      throw AuthException(_message(erreur.code));
    }
  }

  @override
  Future<bool> connecterAvecGoogle() async {
    if (!kIsWeb) {
      throw const AuthException(
        'La connexion Google sur téléphone sera ajoutée avec la version mobile.',
      );
    }

    try {
      await _auth.signInWithPopup(GoogleAuthProvider());
      return true;
    } on FirebaseAuthException catch (erreur) {
      const annulations = {'popup-closed-by-user', 'cancelled-popup-request'};
      if (annulations.contains(erreur.code)) return false;
      throw AuthException(_message(erreur.code));
    }
  }

  @override
  Future<void> changerMotDePasse({
    required String motDePasseActuel,
    required String nouveauMotDePasse,
  }) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw const AuthException('Aucun utilisateur connecté.');
    }

    try {
      // Opération sensible : on prouve d'abord qu'on connaît le mot de passe actuel.
      final identifiants = EmailAuthProvider.credential(
        email: email,
        password: motDePasseActuel,
      );
      await user.reauthenticateWithCredential(identifiants);
      await user.updatePassword(nouveauMotDePasse);
    } on FirebaseAuthException catch (erreur) {
      if (erreur.code == 'wrong-password' ||
          erreur.code == 'invalid-credential') {
        throw const AuthException('Mot de passe actuel incorrect.');
      }
      throw AuthException(_message(erreur.code));
    }
  }

  @override
  Future<void> mettreAJourProfil({
    required String nom,
    String? telephone,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw const AuthException('Aucun utilisateur connecté.');

    final donnees = <String, dynamic>{'nom': nom.trim()};
    if (telephone != null) donnees['telephone'] = telephone;

    try {
      await _profil(user.uid).set(donnees, SetOptions(merge: true));
      await user.updateDisplayName(nom.trim());
    } on FirebaseException catch (erreur) {
      throw AuthException(
        erreur.code == 'permission-denied'
            ? 'Modification refusée. Vérifiez les informations saisies.'
            : "Impossible d'enregistrer le profil. Réessayez.",
      );
    }
  }

  @override
  Future<void> seDeconnecter() async {
    _courant = null;
    await _auth.signOut();
  }

  String _message(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Ce numéro est déjà inscrit. Connectez-vous.';
      case 'invalid-credential':
      case 'user-not-found':
      case 'wrong-password':
        return 'Numéro ou mot de passe incorrect.';
      case 'weak-password':
        return 'Mot de passe trop faible.';
      case 'network-request-failed':
        return 'Pas de connexion internet.';
      case 'too-many-requests':
        return 'Trop de tentatives. Réessayez dans quelques minutes.';
      case 'requires-recent-login':
        return 'Pour votre sécurité, reconnectez-vous puis réessayez.';
      case 'popup-blocked':
        return 'Le navigateur a bloqué la fenêtre Google. '
            'Autorisez les fenêtres surgissantes pour ce site.';
      case 'account-exists-with-different-credential':
        return 'Un compte existe déjà avec cette adresse e-mail.';
      case 'unauthorized-domain':
        return "Ce domaine n'est pas autorisé dans la console Firebase.";
      case 'operation-not-allowed':
        return "Ce mode de connexion n'est pas activé dans la console Firebase.";
      default:
        return 'Une erreur est survenue ($code).';
    }
  }

  @override
  Future<void> reauthentifier({String? motDePasse}) async {
    final user = _auth.currentUser;
    if (user == null) throw const AuthException('Aucun utilisateur connecté.');

    final fournisseurs = user.providerData.map((info) => info.providerId);

    try {
      if (fournisseurs.contains('password')) {
        final email = user.email;
        if (email == null || motDePasse == null || motDePasse.isEmpty) {
          throw const AuthException('Saisissez votre mot de passe.');
        }
        await user.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: email, password: motDePasse),
        );
      } else if (fournisseurs.contains('google.com')) {
        if (!kIsWeb) {
          throw const AuthException(
            'La confirmation Google sur téléphone sera ajoutée '
            'avec la version mobile.',
          );
        }
        await user.reauthenticateWithPopup(GoogleAuthProvider());
      } else {
        throw const AuthException('Mode de connexion non pris en charge.');
      }
    } on FirebaseAuthException catch (erreur) {
      switch (erreur.code) {
        case 'wrong-password':
        case 'invalid-credential':
          throw const AuthException('Mot de passe incorrect.');
        case 'popup-closed-by-user':
        case 'cancelled-popup-request':
          throw const AuthException('Confirmation annulée.');
        case 'user-mismatch':
          throw const AuthException(
            "Ce n'est pas le compte actuellement connecté.",
          );
        default:
          throw AuthException(_message(erreur.code));
      }
    }
  }

  @override
  Future<void> supprimerCompte() async {
    final user = _auth.currentUser;
    if (user == null) throw const AuthException('Aucun utilisateur connecté.');

    try {
      // Le profil d'abord : il faut être connecté pour le supprimer.
      await _profil(user.uid).delete();
      await user.delete();
      _courant = null;
    } on FirebaseAuthException catch (erreur) {
      throw AuthException(_message(erreur.code));
    } on FirebaseException catch (erreur) {
      throw AuthException(
        erreur.code == 'permission-denied'
            ? 'Suppression refusée par les règles de sécurité.'
            : 'Impossible de supprimer le profil. Réessayez.',
      );
    }
  }
}
