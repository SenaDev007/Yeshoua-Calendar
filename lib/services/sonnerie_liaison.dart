/// ⭐ LIAISON DE SONNERIE — pont Flutter ⇄ natif pour l'écran de sonnerie
/// plein écran (demande utilisateur : « quand l'alarme retentit, un écran
/// bien designé s'affiche, comme le système Android le fait »).
///
/// Chaîne complète d'une alarme native (setAlarmClock) :
///   1. AlarmeReceiver démarre AlarmeSonnerieService (son ALARM en boucle +
///      vibration + notification plein écran USE_FULL_SCREEN_INTENT) ;
///   2. la notification lance MainActivity en transportant l'IDENTITÉ de
///      l'alarme (id, titre, corps, son, horodatage) ;
///   3. MainActivity transmet à Flutter :
///      • app fermée/verrouillée → lancement à froid, l'app interroge
///        « alarmeLancee » après le premier rendu ;
///      • app déjà ouverte → poussée immédiate « alarmeDeclenchee »
///        (onNewIntent, launchMode singleTop) ;
///   4. la route /sonnerie s'ouvre AU-DESSUS de tout, avec le fond GIF du
///      type d'alarme, l'horloge animée et le bouton « Arrêter » qui coupe
///      le service natif.
///
/// Le son et la vibration restent gérés par le service NATIF (flux ALARM,
/// même téléphone verrouillé) : l'écran Flutter ne fait que dessiner et
/// commander l'arrêt — aucune double sonnerie possible.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ui/screens/sonnerie_screen.dart';

/// Type d'alarme sonné — détermine le fond et l'habillage de l'écran.
enum TypeSonnerie {
  matin,
  apresmidi,
  meditation,
  soir,
  shabbat,
  fete,
  personnalisee,
  generique,
}

/// Une alarme venant de se déclencher (données natives).
class AlarmeSonnee {
  final int id;
  final TypeSonnerie type;
  final String titre;
  final String corps;
  final String son;

  const AlarmeSonnee({
    required this.id,
    required this.type,
    required this.titre,
    required this.corps,
    required this.son,
  });

  /// Identifiant natif → type d'alarme (mêmes identifiants que le moteur) :
  ///   11 = RHEMA du matin, 13 = RHEMA du soir (12 = préparation, retirée),
  ///   14 = prière de l'après-midi, 15 = méditation ;
  ///   shofars (100+) et rappels (400+/600+) → écran GÉNÉRIQUE ;
  ///   alarmes PERSONNALISÉES (plage réservée à partir de 1000 =
  ///   SettingsStore.idPersonnaliseesBase) → écran NATURE dédié — jardin
  ///   fleuri photoréaliste animé (demande utilisateur v1.0.23 : « une
  ///   image professionnelle, vraiment jolie à voir — la verdure, les
  ///   fleurs, animée » ; les autres fonds restent inchangés) ;
  ///   répétition +5 min (900000 + id) → même type que l'alarme d'origine.
  static TypeSonnerie typeDepuisId(int id) {
    if (id >= 900000) return typeDepuisId(id - 900000);
    if (id >= 1000) return TypeSonnerie.personnalisee;
    return switch (id) {
      11 => TypeSonnerie.matin,
      12 || 13 => TypeSonnerie.soir,
      14 => TypeSonnerie.apresmidi,
      15 => TypeSonnerie.meditation,
      _ => TypeSonnerie.generique,
    };
  }

  static AlarmeSonnee depuisNatif(Map<Object?, Object?> donnees) {
    final id = (donnees['id'] as num?)?.toInt() ?? -1;
    final titre = (donnees['titre'] as String?)?.isNotEmpty == true
        ? donnees['titre'] as String
        : 'Alarme spirituelle';
    // SOLENNITÉS (v1.0.27 — demande utilisateur) : les shofars
    // (100-399) ouvrent l'écran DE LEUR solennité — Shabbat ou fête —
    // avec un fond animé dédié (les photos intégrées). Le TITRE natif
    // porte le type (« Shofar — entrée du Shabbat » / « entrée de
    // <Fête> ») ; l'identifiant seul ne suffit pas à les distinguer.
    var type = typeDepuisId(id);
    if (id >= 100 && id < 400) {
      final bas = titre.toLowerCase();
      type = (bas.contains('shabbat') || bas.contains('sabbat'))
          ? TypeSonnerie.shabbat
          : TypeSonnerie.fete;
    }
    return AlarmeSonnee(
      id: id,
      type: type,
      titre: titre,
      corps: donnees['corps'] as String? ?? '',
      son: donnees['son'] as String? ?? 'shofar',
    );
  }
}

class SonnerieLiaison {
  SonnerieLiaison._();
  static final SonnerieLiaison instance = SonnerieLiaison._();

  static const MethodChannel _canal = MethodChannel('horloge_celeste/sonnerie');

  /// Clé du navigateur racine (posée sur le MaterialApp) : la route de
  /// sonnerie s'ouvre au-dessus de TOUT, même depuis main() sans contexte.
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  bool _attachee = false;
  String? _derniereCle;
  DateTime? _derniereOuverture;

  /// Enregistre le gestionnaire des poussées natives. À appeler une fois
  /// dans main(), avant la navigation.
  void attacher() {
    if (_attachee) return;
    _attachee = true;
    _canal.setMethodCallHandler((appel) async {
      if (appel.method == 'alarmeDeclenchee') {
        final donnees = Map<Object?, Object?>.from(
            appel.arguments as Map? ?? const {});
        _ouvrirEcran(donnees);
      }
      return null;
    });
  }

  /// LANCEMENT À FROID : l'app a été ouverte par la notification plein
  /// écran (téléphone verrouillé, écran éteint) — l'alarme portée par
  /// l'intent de démarrage est extraite après le premier rendu.
  Future<void> verifierAlarmeLancee() async {
    try {
      final donnees =
          await _canal.invokeMapMethod<Object?, Object?>('alarmeLancee');
      if (donnees != null) _ouvrirEcran(donnees);
    } catch (_) {
      // Plateforme sans ce canal (tests) : rien à ouvrir.
    }
  }

  void _ouvrirEcran(Map<Object?, Object?> donnees) {
    try {
      final horodatage = (donnees['horodatage'] as num?)?.toInt() ?? 0;
      // FRAÎCHEUR : l'alarme vient de se déclencher (≤ 2 minutes). Au-delà,
      // c'est le reste d'un intent ancien (app rouverte bien après la
      // sonnerie de 5 minutes) — ignoré, pas d'écran fantôme.
      if (horodatage > 0 &&
          DateTime.now().millisecondsSinceEpoch - horodatage >
              const Duration(minutes: 2).inMilliseconds) {
        return;
      }
      final cle = '${donnees['id']}-${horodatage ~/ 60000}';
      final maintenant = DateTime.now();
      // Anti-doublon : la même alarme ne rouvre pas l'écran deux fois en
      // 90 s (push onNewIntent + réponse alarmeLancee par exemple).
      if (cle == _derniereCle &&
          _derniereOuverture != null &&
          maintenant.difference(_derniereOuverture!) <
              const Duration(seconds: 90)) {
        return;
      }
      final nav = navigatorKey.currentState;
      if (nav == null) return;
      _derniereCle = cle;
      _derniereOuverture = maintenant;
      nav.push(MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) =>
            SonnerieScreen(alarme: AlarmeSonnee.depuisNatif(donnees)),
      ));
    } catch (_) {
      // L'affichage de l'écran ne doit JAMAIS faire planter l'app : la
      // sonnerie native continue en attendant le prochain déclenchement.
    }
  }

  /// Bouton « Arrêter » de l'écran de sonnerie : coupe le service natif
  /// (boucle sonore flux ALARM + vibration + notification).
  Future<void> arreter() async {
    try {
      await _canal.invokeMethod('arreterSonnerie');
    } catch (_) {
      // Service déjà arrêté (auto-stop 5 minutes) : rien à couper.
    }
  }
}
