/// ⭐ ALARMES NATIVES — passerelle Dart ⇄ Kotlin vers AlarmManager.
///
/// Toute la planification passe maintenant par la méthode-channelle
/// « horloge_celeste/alarmes » :
///   • alarme    → setAlarmClock + service de sonnerie plein écran
///     (son en boucle flux ALARM + vibration + reprise au boot) ;
///   • rappel    → setExactAndAllowWhileIdle + notification sonore.
/// C'est l'API des vraies horloges-réveils : insensible aux permissions
/// d'alarmes exactes, au Doze et aux OEM agressifs (Xiaomi, Oppo…).
library;

import 'package:flutter/services.dart';

class AlarmeNative {
  AlarmeNative._();

  static const MethodChannel _canal = MethodChannel('horloge_celeste/alarmes');

  /// Modes natifs.
  static const String modeAlarme = 'alarme';
  static const String modeRappel = 'rappel';

  /// Planifie (ou replanifie) une alarme native.
  ///
  /// [quotidienne] : si vrai, [heure]/[minute] définissent la répétition —
  /// le code natif réarme chaque jour au lendemain, sans jamais rouvrir
  /// l'application. Sinon [instant] fixe le déclenchement unique.
  static Future<void> planifier({
    required int id,
    required String titre,
    required String corps,
    required String son,
    required String mode,
    DateTime? instant,
    int? heure,
    int? minute,
  }) async {
    try {
      await _canal.invokeMethod('planifierAlarme', {
        'id': id,
        'titre': titre,
        'corps': corps,
        'son': son,
        'mode': mode,
        'epochMs': (instant ?? DateTime.now()).millisecondsSinceEpoch,
        'repetitionHeure': (heure ?? -1),
        'repetitionMinute': (minute ?? -1),
      });
    } catch (_) {
      // Canal indisponible (test unitaire, exécution web…) : silencieux —
      // la replanification suivante retentera.
    }
  }

  /// Annule une alarme native.
  static Future<void> annuler(int id) async {
    try {
      await _canal.invokeMethod('annulerAlarme', {'id': id});
    } catch (_) {
      // Silencieux — même règle que planifier.
    }
  }

  /// Annule toutes les alarmes natives (reprogrammation complète).
  static Future<void> annulerTout() async {
    try {
      await _canal.invokeMethod('annulerToutAlarmes');
    } catch (_) {
      // Silencieux — même règle que planifier.
    }
  }

  /// STATUT D'ARMEMENT RÉEL (v1.0.24, enrichi v1.0.25) : l'état VRAI des
  /// alarmes natives tel que le téléphone le porte —
  ///   • alarmes : liste persistée native (id, titre, epochMs, mode,
  ///     repHeure, repMinute) ;
  ///   • prochainSystemeMs : prochaine alarme « horloge » réellement portée
  ///     par AlarmManager (nextAlarmClock, toutes applications confondues) —
  ///     -1 si le système ne porte AUCUNE alarme (surcouche ayant annulé
  ///     les alarmes armées au force-stop) ;
  ///   • batterieExemptee : exemption d'optimisation de batterie — la
  ///     cause n°1 des alarmes bloquées (Xiaomi, Oppo, Samsung…).
  /// La carte « Fiabilité des alarmes » de la page Alarmes affiche ce
  /// diagnostic honnête : persistance + confirmation système + batterie.
  static Future<StatutAlarmesNatives> statutDetaille() async {
    try {
      final reponse =
          await _canal.invokeMapMethod<Object?, Object?>('statutAlarmes');
      if (reponse == null) return const StatutAlarmesNatives.vide();
      final liste = (reponse['alarmes'] as List?) ?? const [];
      return StatutAlarmesNatives(
        alarmes: liste
            .map((e) => Map<Object?, Object?>.from(e as Map))
            .toList(),
        prochainSystemeMs: (reponse['prochainSystemeMs'] as num?)?.toInt() ?? -1,
        batterieExemptee: reponse['batterieExemptee'] as bool? ?? true,
      );
    } catch (_) {
      // Canal indisponible (tests, web) : statut vide, jamais d'exception.
      return const StatutAlarmesNatives.vide();
    }
  }

  /// Ouvre la page « Démarrage automatique » de la surcouche constructeur
  /// (Xiaomi MIUI, Oppo/Realme/OnePlus, Vivo, Huawei/Honor, Samsung) ou,
  /// en repli, la page système de l'application — c'est LE réglage qui
  /// empêche le téléphone de forcer l'arrêt de l'app (et d'annuler ses
  /// alarmes) au balayage des récents. Retourne false si rien n'a pu
  /// s'ouvrir (appareil non couvert).
  static Future<bool> ouvrirReglagesOem() async {
    try {
      return await _canal.invokeMethod<bool>('ouvrirReglagesOem') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// SOLENNITÉS (v1.0.27) — demande utilisateur : « Shabbat et les autres
  /// fêtes de l'Alliance doivent primer sur l'alarme ordinaire ». Pousse
  /// au natif les intervalles [entrée, sortie) en millisecondes des
  /// Shabbats et fêtes à venir (EvenementShofar) : toute alarme ORDINAIRE
  /// (identifiants < 100) déclenchant DANS un intervalle fait silence —
  /// le shofar de la solennité sonne à sa place.
  static Future<void> definirExclusions(
    List<({DateTime entree, DateTime sortie})> solennites,
  ) async {
    try {
      await _canal.invokeMethod('definirExclusions', {
        'intervalles': solennites
            .map((s) => [
                  s.entree.millisecondsSinceEpoch,
                  s.sortie.millisecondsSinceEpoch,
                ])
            .toList(),
      });
    } catch (_) {
      // Canal indisponible (tests, web) : silencieux — les alarmes
      // ordinaires sonneront normalement jusqu'à la prochaine poussée.
    }
  }

  /// SENTINELLE (v1.0.27) : après chaque reprogrammation — le service de
  /// premier plan gardien des alarmes est (re)démarré ou actualisé : le
  /// processus reste vivant et hors de l'état « arrêtée » tant que des
  /// alarmes sont armées (bouclier contre le force-stop des surcouches).
  static Future<void> sentinelleActualiser() async {
    try {
      await _canal.invokeMethod('sentinelleActualiser');
    } catch (_) {
      // Canal indisponible : silencieux — le natif actualise aussi la
      // sentinelle à chaque déclenchement et à chaque boot.
    }
  }
}

/// Diagnostic RÉEL des alarmes natives (v1.0.25) — renvoyé par le code
/// Kotlin : persistance des alarmes armées + état système AlarmManager +
/// exemption de batterie. Voir [AlarmeNative.statutDetaille].
class StatutAlarmesNatives {
  /// Alarmes armées (persistance native) : id, titre, epochMs, mode,
  /// repHeure, repMinute.
  final List<Map<Object?, Object?>> alarmes;

  /// Prochaine alarme « horloge » réellement portée par le SYSTÈME
  /// (AlarmManager.nextAlarmClock, toutes applications confondues) ;
  /// -1 si le système n'en porte AUCUNE (alarmes annulées par la
  /// surcouche au force-stop — c'est l'avertissement clé de la carte
  /// « Fiabilité des alarmes »).
  final int prochainSystemeMs;

  /// Exemption d'optimisation de batterie accordée (cause n°1 des alarmes
  /// bloquées sur Xiaomi / Oppo / Samsung / Honor…).
  final bool batterieExemptee;

  const StatutAlarmesNatives({
    required this.alarmes,
    this.prochainSystemeMs = -1,
    this.batterieExemptee = true,
  });

  const StatutAlarmesNatives.vide()
      : alarmes = const [],
        prochainSystemeMs = -1,
        batterieExemptee = true;
}
