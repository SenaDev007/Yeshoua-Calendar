/// ⭐ STORE DE PARAMÈTRES — §13 (gestion des données et fiabilité).
///
/// Conservation locale (shared_preferences) :
///   • préférences d'affichage (horloge numérique/analogique) ;
///   • paramètres de localisation + fuseau horaire ;
///   • préférences d'alarme (les 3 RHEMA) ;
///   • derniers horaires solaires calculés + dernière date biblique
///     synchronisée + dernière transition traitée (anti-doublon §14).
library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';

/// Configuration de position de l'utilisateur.
class PositionUtilisateur {
  final double latitude;
  final double longitude;
  final String libelle; // « Cotonou, Bénin » ou « Position manuelle »
  final String fuseau; // IANA
  final bool automatique; // obtenu par GPS ?

  const PositionUtilisateur({
    required this.latitude,
    required this.longitude,
    required this.libelle,
    required this.fuseau,
    this.automatique = false,
  });

  Map<String, dynamic> toJson() => {
        'lat': latitude,
        'lon': longitude,
        'libelle': libelle,
        'fuseau': fuseau,
        'auto': automatique,
      };

  static PositionUtilisateur fromJson(Map<String, dynamic> json) =>
      PositionUtilisateur(
        latitude: (json['lat'] as num?)?.toDouble() ?? AppConfig.latitudeDefaut,
        longitude:
            (json['lon'] as num?)?.toDouble() ?? AppConfig.longitudeDefaut,
        libelle: json['libelle'] as String? ?? AppConfig.villeDefaut,
        fuseau: json['fuseau'] as String? ?? AppConfig.fuseauDefaut,
        automatique: json['auto'] as bool? ?? false,
      );

  static const defaut = PositionUtilisateur(
    latitude: AppConfig.latitudeDefaut,
    longitude: AppConfig.longitudeDefaut,
    libelle: AppConfig.villeDefaut,
    fuseau: AppConfig.fuseauDefaut,
  );
}

/// Préférences d'une alarme spirituelle (§8) — horaires réglables.
class AlarmePrefs {
  final bool activee;
  final bool vibration;
  final String son;
  final String message;

  /// RHEMA du matin : heure locale choisie (défaut 05 h 00).
  final int heure;
  final int minute;

  /// Préparation du soir : minutes avant le coucher réel (défaut 5).
  final int minutesAvant;

  /// RHEMA du soir : DÉCALAGE réglable par rapport au coucher du soleil
  /// réel (demande utilisateur v1.0.23 : « on n'arrive pas à modifier
  /// l'heure pour l'alarme du soir »). 0 = sonne exactement au coucher
  /// (défaut, norme biblique §7) ; positif = minutes APRÈS le coucher ;
  /// négatif = minutes AVANT. L'ancre reste le coucher réel : l'heure
  /// sonnée suit les saisons au lieu d'être une heure civile figée.
  final int decalageCoucher;

  const AlarmePrefs({
    this.activee = true,
    this.vibration = true,
    this.son = 'shofar',
    required this.message,
    this.heure = 5,
    this.minute = 0,
    this.minutesAvant = 5,
    this.decalageCoucher = 0,
  });

  AlarmePrefs copyWith({
    bool? activee,
    bool? vibration,
    String? son,
    String? message,
    int? heure,
    int? minute,
    int? minutesAvant,
    int? decalageCoucher,
  }) =>
      AlarmePrefs(
        activee: activee ?? this.activee,
        vibration: vibration ?? this.vibration,
        son: son ?? this.son,
        message: message ?? this.message,
        heure: heure ?? this.heure,
        minute: minute ?? this.minute,
        minutesAvant: minutesAvant ?? this.minutesAvant,
        decalageCoucher: decalageCoucher ?? this.decalageCoucher,
      );

  Map<String, dynamic> toJson() => {
        'activee': activee,
        'vibration': vibration,
        'son': son,
        'message': message,
        'heure': heure,
        'minute': minute,
        'minutesAvant': minutesAvant,
        'decalageCoucher': decalageCoucher,
      };

  /// [heureDefaut] / [minuteDefaut] : les alarmes à heure fixe n'ont pas
  /// toutes le même rendez-vous par défaut — 05 h 00 pour le RHEMA du
  /// matin, 13 h 00 pour la prière de l'après-midi (Mincha), 19 h 00 pour
  /// la méditation (réglables §8.4).
  static AlarmePrefs fromJson(Map<String, dynamic> json,
          {int heureDefaut = 5, int minuteDefaut = 0}) =>
      AlarmePrefs(
        activee: json['activee'] as bool? ?? true,
        vibration: json['vibration'] as bool? ?? true,
        son: json['son'] as String? ?? 'shofar',
        message: json['message'] as String? ?? '',
        heure: json['heure'] as int? ?? heureDefaut,
        minute: json['minute'] as int? ?? minuteDefaut,
        minutesAvant: json['minutesAvant'] as int? ?? 5,
        decalageCoucher: json['decalageCoucher'] as int? ?? 0,
      );
}

/// ALARME PERSONNALISÉE (§8.5) — créée par l'utilisateur pour n'importe
/// quelle heure et n'importe quelle tâche (réveil libre, rappel de prière,
/// tâche du jour…). Répétition quotidienne à l'heure choisie, sonnerie au
/// choix (shofar / cloche / harpe / silence), vibration optionnelle.
class AlarmePersonnalisee {
  final int id; // identifiant natif stable des notifications
  final String libelle; // tâche / nom affiché
  final AlarmePrefs prefs; // activee, vibration, son, message, heure, minute

  const AlarmePersonnalisee({
    required this.id,
    required this.libelle,
    required this.prefs,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'libelle': libelle,
        'prefs': prefs.toJson(),
      };

  static AlarmePersonnalisee fromJson(Map<String, dynamic> json) =>
      AlarmePersonnalisee(
        id: json['id'] as int,
        libelle: json['libelle'] as String? ?? 'Alarme',
        prefs: AlarmePrefs.fromJson(
            Map<String, dynamic>.from(json['prefs'] as Map? ?? const {})),
      );
}

class SettingsStore {
  SettingsStore._();
  static final SettingsStore instance = SettingsStore._();

  SharedPreferences? _prefs;

  Future<void> initialiser() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  SharedPreferences get prefs => _prefs!;

  // ── Clés canoniques ──
  static const clePosition = 'hc_position';
  static const cleHorlogeAnalogique = 'hc_horloge_analogique';
  static const cleAlarmeMatin = 'hc_alarme_matin';
  static const cleAlarmeApresMidi = 'hc_alarme_apres_midi';
  static const cleAlarmeMeditation = 'hc_alarme_meditation';
  static const cleAlarmePreparation = 'hc_alarme_preparation';
  static const cleAlarmeSoir = 'hc_alarme_soir';
  static const cleAlarmesPersonnalisees = 'hc_alarmes_personnalisees';
  static const cleCompteurPersonnalisees = 'hc_alarmes_pers_compteur';
  static const cleModeHebreu = 'hc_mode_hebreu';
  static const cleDerniereTransition = 'hc_derniere_transition';
  static const cleEtatTemporel = 'hc_etat_temporel';
  static const cleHistoriqueNotifications = 'hc_historique_notifications';
  static const clePremierLancement = 'hc_premier_lancement';

  // ── Affichage ──
  /// Trotteuse FLUIDE (~30 img/s) sinon tic-tac par seconde (économie).
  static const cleTrotteuseFluide = 'hc_trotteuse_fluide';

  // ── Position (§9) ──

  PositionUtilisateur position() {
    final brut = prefs.getString(clePosition);
    if (brut == null) return PositionUtilisateur.defaut;
    try {
      return PositionUtilisateur.fromJson(
          Map<String, dynamic>.from(jsonDecode(brut) as Map));
    } catch (_) {
      return PositionUtilisateur.defaut;
    }
  }

  /// Une position a-t-elle DÉJÀ été choisie/enregistrée ? (faux tant que
  /// l'utilisateur n'a rien choisi — la détection automatique du pays au
  /// premier lancement ne doit JAMAIS écraser un choix existant.)
  bool positionEstConfiguree() => prefs.getString(clePosition) != null;

  Future<void> sauvegarderPosition(PositionUtilisateur p) =>
      prefs.setString(clePosition, jsonEncode(p.toJson()));

  // ── Préférences d'affichage ──

  bool horlogeAnalogique() => prefs.getBool(cleHorlogeAnalogique) ?? false;

  Future<void> sauvegarderHorlogeAnalogique(bool v) =>
      prefs.setBool(cleHorlogeAnalogique, v);

  // ── Mode hébraïque (§7) — translittération des jours ──

  bool modeHebreu() => prefs.getBool(cleModeHebreu) ?? false;

  Future<void> sauvegarderModeHebreu(bool v) => prefs.setBool(cleModeHebreu, v);

  // ── Alarmes (§8.4) ──

  /// Lecture des préférences d'une alarme spirituelle. [heureDefaut] et
  /// [minuteDefaut] s'appliquent quand la clé n'existe pas encore
  /// (première installation) — chaque alarme a son rendez-vous propre.
  AlarmePrefs alarme(String cle, String messageDefaut,
      {int heureDefaut = 5, int minuteDefaut = 0}) {
    final brut = prefs.getString(cle);
    if (brut == null) {
      return AlarmePrefs(
          message: messageDefaut,
          heure: heureDefaut,
          minute: minuteDefaut);
    }
    try {
      final json = Map<String, dynamic>.from(jsonDecode(brut) as Map);
      return AlarmePrefs.fromJson(
        json,
        heureDefaut: heureDefaut,
        minuteDefaut: minuteDefaut,
      ).copyWith(
        message: (json['message'] as String?)?.isEmpty ?? true
            ? messageDefaut
            : json['message'] as String,
      );
    } catch (_) {
      return AlarmePrefs(
          message: messageDefaut,
          heure: heureDefaut,
          minute: minuteDefaut);
    }
  }

  Future<void> sauvegarderAlarme(String cle, AlarmePrefs a) =>
      prefs.setString(cle, jsonEncode(a.toJson()));

  // ── Alarmes personnalisées (§8.5) ──

  /// Plage d'identifiants natifs réservée aux alarmes personnalisées
  /// (hors RHEMA 11-13, soirées 30+/50+, shofars 100+/400+).
  static const int idPersonnaliseesBase = 1000;

  List<AlarmePersonnalisee> alarmesPersonnalisees() {
    final brut = prefs.getString(cleAlarmesPersonnalisees);
    if (brut == null) return const [];
    try {
      final liste = jsonDecode(brut) as List;
      return liste
          .map((e) =>
              AlarmePersonnalisee.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> sauvegarderAlarmesPersonnalisees(
          List<AlarmePersonnalisee> alarmes) =>
      prefs.setString(cleAlarmesPersonnalisees,
          jsonEncode(alarmes.map((a) => a.toJson()).toList()));

  /// Prochain identifiant natif libre (compteur persisté — jamais de
  /// collision après désactivation/suppression d'alarmes).
  int prochainIdPersonnalisee() {
    final n = prefs.getInt(cleCompteurPersonnalisees) ?? 0;
    prefs.setInt(cleCompteurPersonnalisees, n + 1);
    return idPersonnaliseesBase + n;
  }

  // ── État temporel persisté (§13 / §14) ──

  String? derniereTransition() => prefs.getString(cleDerniereTransition);

  Future<void> sauvegarderDerniereTransition(String cle) =>
      prefs.setString(cleDerniereTransition, cle);

  String? etatTemporelJson() => prefs.getString(cleEtatTemporel);

  Future<void> sauvegarderEtatTemporel(String json) =>
      prefs.setString(cleEtatTemporel, json);

  // ── Historique des notifications (§8.4) ──

  List<Map<String, dynamic>> historiqueNotifications() {
    final brut = prefs.getString(cleHistoriqueNotifications);
    if (brut == null) return const [];
    try {
      final liste = jsonDecode(brut) as List;
      return liste.cast<Map<String, dynamic>>().toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> ajouterHistorique(String titre, String corps, DateTime instant) {
    final liste = historiqueNotifications()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    liste.insert(0, {
      'titre': titre,
      'corps': corps,
      'instant': instant.toIso8601String(),
    });
    if (liste.length > 30) liste.removeRange(30, liste.length);
    return prefs.setString(cleHistoriqueNotifications, jsonEncode(liste));
  }

  bool premierLancementFait() => prefs.getBool(clePremierLancement) ?? false;

  Future<void> marquerPremierLancement() =>
      prefs.setBool(clePremierLancement, true);

  // ── Affichage ──

  bool trotteuseFluide() => prefs.getBool(cleTrotteuseFluide) ?? true;

  Future<void> sauvegarderTrotteuseFluide(bool v) =>
      prefs.setBool(cleTrotteuseFluide, v);
}
