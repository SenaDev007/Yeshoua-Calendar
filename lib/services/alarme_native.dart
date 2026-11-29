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
      // Silencieux.
    }
  }
}
