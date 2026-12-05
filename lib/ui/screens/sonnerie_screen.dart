/// ⭐ ÉCRAN DE SONNERIE PLEIN ÉCRAN — demande utilisateur : « quand
/// l'alarme retentit, un écran bien designé s'affiche, comme le système
/// Android le fait ».
///
///   • FOND ANIMÉ du type d'alarme, au format mobile (9:19) :
///       matin → lever du soleil, après-midi → zénith, méditation →
///       Écritures, soir → nuit, PERSONNALISÉE → jardin fleuri
///       photoréaliste animé (WebP, v1.0.23), autres → cadran générique
///       doré ;
///   • HORLOGE ANALOGIQUE FONCTIONNELLE au centre (demande utilisateur
///       v1.0.22) : la MÊME horloge que sur la page Horloge — cadran 24 h,
///       aiguilles à l'heure civile réelle, arc du cycle biblique, médaillon
///       Aleph Tav — réduite à 220 px pour l'écran de sonnerie ;
///   • PETITE ICÔNE LUCIDE « alarm-clock » près du badge (réduite, pulsante)
///       — ne chevauche PAS l'horloge analogique (demande utilisateur) ;
///   • TOUTES les informations : badge « alarme en cours », type,
///       titre, message, date ;
///   • RÉPÉTITION +5 minutes (demande utilisateur v1.0.18) : reprogramme
///       LA MÊME alarme 5 minutes plus tard via la chaîne native
///       setAlarmClock (plein écran + flux ALARM + vibration) ;
///   • GLISSER VERS LE HAUT POUR ARRÊTER (demande utilisateur v1.0.22 :
///       « pas un bouton, juste un texte stylé avec une flèche vers le
///       haut ») — texte doré + flèche animée, sans conteneur-bouton ;
///       relâchée au-delà du seuil, elle coupe la sonnerie native via
///       SonnerieLiaison.
///
/// Le son et la vibration restent portés par le service natif
/// (AlarmeSonnerieService) — l'écran ne double jamais la sonnerie.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horloge_celeste_engine/horloge_celeste_engine.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/formatters.dart';
import '../../services/alarme_native.dart';
import '../../services/sonnerie_liaison.dart';
import '../../state/horloge_controller.dart';
import '../../state/settings_controller.dart';
import '../widgets/horloge_analogique.dart';

class SonnerieScreen extends ConsumerStatefulWidget {
  const SonnerieScreen({super.key, required this.alarme});

  final AlarmeSonnee alarme;

  @override
  ConsumerState<SonnerieScreen> createState() => _SonnerieScreenState();
}

class _SonnerieScreenState extends ConsumerState<SonnerieScreen>
    with SingleTickerProviderStateMixin {
  /// Pulsation générale (badge, halo) au rythme de la sonnerie.
  late final AnimationController _pulsation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
    lowerBound: 0.0,
    upperBound: 1.0,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulsation.dispose();
    super.dispose();
  }

  /// Habillage selon le type : (fond, libellé, icône, animation Ken
  /// Burns). Les GIF intégrés restent animés nativement ; les PHOTOS
  /// (Shabbat, fêtes, coucher du soleil — v1.0.27, demande utilisateur :
  /// « ces images-là en arrière-plan animées » + « un GIF vraiment
  /// personnalisé au coucher du soleil, une image professionnelle »)
  /// reçoivent une animation Ken Burns lente et majestueuse.
  (String, String, IconData, bool) get _habillage => switch (widget.alarme.type) {
        TypeSonnerie.matin => (
          'assets/images/sonnerie-matin.gif',
          'RHEMA du matin',
          Icons.wb_sunny_outlined,
          false,
        ),
        TypeSonnerie.apresmidi => (
          'assets/images/sonnerie-apresmidi.gif',
          'Prière de l\u2019après-midi — Mincha',
          Icons.light_mode_outlined,
          false,
        ),
        TypeSonnerie.meditation => (
          'assets/images/sonnerie-meditation.gif',
          'Méditation des Écritures',
          Icons.self_improvement,
          false,
        ),
        // COUCHER DU SOLEIL — image professionnelle générée sur mesure
        // (v1.0.27) : l'ancien GIF générique était jugé peu gratifiant.
        TypeSonnerie.soir => (
          'assets/images/sonnerie-coucher.png',
          'RHEMA du soir',
          Icons.nightlight_outlined,
          true,
        ),
        // SHABBAT — la photo intégrée de l'utilisateur, animée Ken Burns.
        TypeSonnerie.shabbat => (
          'assets/images/fetes/photos/shabbat.jpg',
          'Shabbat — entrée au coucher du soleil',
          Icons.auto_awesome_outlined,
          true,
        ),
        // FÊTE DE L'ALLIANCE — la photo de LA fête concernée (Pessah,
        // Souccot, Shavouot…), animée Ken Burns.
        TypeSonnerie.fete => (
          _imageFete(widget.alarme.titre),
          _libelleFete,
          Icons.celebration_outlined,
          true,
        ),
        // ALARMES PERSONNALISÉES (demande utilisateur v1.0.23) : jardin
        // fleuri PROFESSIONNEL animé (WebP photoréaliste — Ken Burns lent
        // + pollen doré), en lieu et place de l'ancien fond générique
        // vectoriel jugé peu gratifiant. Les autres types ne changent pas.
        TypeSonnerie.personnalisee => (
          'assets/images/sonnerie-personnalisee.webp',
          'Alarme personnalisée',
          Icons.add_alarm_outlined,
          false,
        ),
        TypeSonnerie.generique => (
          'assets/images/sonnerie-generique.gif',
          'Alarme spirituelle',
          Icons.notifications_active,
          false,
        ),
      };

  /// Libellé de la fête — titre natif « Shofar — entrée de <Fête> »
  /// élagué du préfixe pour le badge de l'écran.
  String get _libelleFete {
    final t = widget.alarme.titre;
    for (final prefixe in const [
      'Shofar — entrée de ',
      'Shofar — entrée d\u2019',
      'Shofar — entrée du ',
    ]) {
      if (t.startsWith(prefixe)) return t.substring(prefixe.length);
    }
    return t;
  }

  /// Photo de LA fête concernée (photos intégrées à la demande de
  /// l'utilisateur) — le titre natif contient le nom de la fête.
  String _imageFete(String titre) {
    final bas = titre.toLowerCase();
    if (bas.contains('pessah') ||
        bas.contains('pâque') ||
        bas.contains('paque') ||
        bas.contains('matsot') ||
        bas.contains('pains')) {
      return 'assets/images/fetes/photos/pessah.jpg';
    }
    if (bas.contains('shavouot') ||
        bas.contains('semaines') ||
        bas.contains('pentec')) {
      return 'assets/images/fetes/photos/shavouot.jpg';
    }
    if (bas.contains('souccot') || bas.contains('taberna')) {
      return 'assets/images/fetes/photos/souccot.jpg';
    }
    if (bas.contains('kippour')) {
      return 'assets/images/fetes/photos/yom_kippour.jpg';
    }
    if (bas.contains('teroua') ||
        bas.contains('trompette') ||
        bas.contains('tête de l') ||
        bas.contains('tete de l') ||
        bas.contains('rosh')) {
      return 'assets/images/fetes/photos/tete_annee.jpg';
    }
    if (bas.contains('reshit') ||
        bas.contains('katzir') ||
        bas.contains('prémices') ||
        bas.contains('premices') ||
        bas.contains('moisson')) {
      return 'assets/images/fetes/photos/reshit_katzir.jpg';
    }
    if (bas.contains('shemini') || bas.contains('atzeret')) {
      return 'assets/images/fetes/photos/shemini_atzeret.jpg';
    }
    return 'assets/images/fetes/photos/tete_annee.jpg';
  }

  Future<void> _arreter() async {
    await SonnerieLiaison.instance.arreter();
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  /// RÉPÉTITION +5 MIN (demande utilisateur v1.0.18) : coupe la sonnerie
  /// en cours et reprogramme LA MÊME alarme 5 minutes plus tard, par la
  /// chaîne native setAlarmClock — plein écran, son flux ALARM et
  /// vibration, exactement comme un déclenchement normal.
  ///
  /// Identifiant DÉDIÉ (900000 + id) : n'écrase JAMAIS l'alarme
  /// quotidienne du lendemain (déjà réarmée par AlarmeReceiver sous
  /// l'identifiant d'origine) ni les alarmes personnalisées. Un second
  /// appui avant la répétition remplace simplement la répétition en
  /// attente (FLAG_UPDATE_CURRENT natif, même identifiant).
  Future<void> _repetir() async {
    await SonnerieLiaison.instance.arreter();
    await AlarmeNative.planifier(
      id: 900000 + widget.alarme.id,
      titre: widget.alarme.titre,
      corps: widget.alarme.corps,
      son: widget.alarme.son,
      mode: AlarmeNative.modeAlarme,
      instant: DateTime.now().add(const Duration(minutes: 5)),
    );
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    // ── MÊME SOURCE DE VÉRITÉ que Accueil, Horloge, Temps biblique,
    //    Calendrier : l'état Riverpod central. Le [jourBiblique] qu'il
    //    expose BASCULE AU COUCHER DU SOLEIL RÉEL (§7 — calculé par
    //    BiblicalCalendarAdapter.jourBibliqueActuel, jamais à minuit), et
    //    son [dateGregorienne] est la date civile DU JOUR BIBLIQUE EN COURS
    //    — donc elle aussi bascule au coucher (défaut v1.0.15 : avant on
    //    affichait DateTime.now(), figé jusqu'à minuit civil).
    final etat = ref.watch(horlogeProvider);
    final settings = ref.watch(settingsProvider);
    final maintenant = etat.maintenant;
    final jour = etat.jourBiblique;
    final (fond, libelle, icone, kenBurns) = _habillage;

    // ── Même logique que l'écran Horloge : période (nuit/jour) + dernier
    //    coucher réel (origine du cadran biblique 24 h de l'horloge).
    final periode = etat.periode;
    final enNuit = periode is NuitEnCours;
    DateTime? dernierCoucher;
    if (etat.solarJour?.calculable ?? false) {
      final coucherJour = etat.solarJour!.coucher;
      if (coucherJour != null && !etat.maintenant.isBefore(coucherJour)) {
        dernierCoucher = coucherJour;
      } else {
        dernierCoucher = etat.solarPrecedent?.coucher;
      }
    }
    return PopScope(
      // Retour système = arrêter la sonnerie (jamais la laisser sonner
      // sans écran ouvert devant).
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) SonnerieLiaison.instance.arreter();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // ── Fond animé du type d'alarme : GIF intégré (matin,
            //    après-midi, méditation, personnalisée, générique) ou
            //    PHOTO animée Ken Burns (Shabbat, fête, coucher du
            //    soleil — v1.0.27, demande utilisateur) ──
            if (kenBurns)
              _KenBurns(image: fond)
            else
              Image.asset(
                fond,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              ),
            // ── Voile sombre : lisibilité des textes blancs ──
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.ardoise.withValues(alpha: 0.55),
                    AppColors.ardoise.withValues(alpha: 0.30),
                    AppColors.ardoise.withValues(alpha: 0.80),
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 14),
                  // ── Badge pulsant « alarme en cours » ──
                  _badge(),
                  const SizedBox(height: 10),
                  // ── Petite icône Lucide alarm-clock (pulsante) près du
                  //    badge — réduite pour ne PAS chevaucher l'horloge
                  //    analogique fonctionnelle au centre (demande
                  //    utilisateur v1.0.22). ──
                  _IconeLucideCompacte(pulsation: _pulsation),
                  const Spacer(),
                  // ── HORLOGE ANALOGIQUE FONCTIONNELLE — la MÊME que sur
                  //    la page Horloge (demande utilisateur v1.0.22) :
                  //    cadran 24 h, aiguilles à l'heure civile réelle,
                  //    arc du cycle biblique depuis le dernier coucher,
                  //    médaillon Aleph Tav. Réduite à 220 px. ──
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: HorlogeAnalogique(
                      nuit: enNuit,
                      dernierCoucher: dernierCoucher,
                      trotteuseFluide: settings.trotteuseFluide,
                    ),
                  ),
                  const Spacer(),
                  // ── Type d'alarme ──
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.orSolaire.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                          color: AppColors.orSolaire.withValues(alpha: 0.55)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icone,
                            color: AppColors.orSolaire, size: 18),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            libelle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.orSolaire,
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // ── Titre et message de l'alarme ──
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Text(
                      widget.alarme.titre,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 21,
                        height: 1.25,
                      ),
                    ),
                  ),
                  if (widget.alarme.corps.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 30),
                      child: Text(
                        widget.alarme.corps,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 13.5,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  // ── Heure civile numérique (à la seconde) — l'heure
                  //    civile réelle reste visible (§6.1), comme sur
                  //    l'écran Horloge et l'écran Accueil. ──
                  Text(
                    '${_2(maintenant.hour)}:${_2(maintenant.minute)}:'
                    '${_2(maintenant.second)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 46,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // ── DATE BIBLIQUE — bascule au COUCHER DU SOLEIL réel
                  //    (§7), EXACTEMENT comme Accueil / Horloge / Calendrier
                  //    : [jour] vient du horlogeProvider, dont le tick
                  //    chaque seconde évalue la transition au coucher réel
                  //    (HorlogeController._tick → evaluerTransition →
                  //    recalculerComplet). Si la sonnerie dure au-delà du
                  //    coucher, la date affichée ici change EN DIRECT. ──
                  if (jour != null) ...[
                    Text(
                      '${jour.jourDuMois} '
                      '${moisHebreuAvecNumero(jour.mois, jour.nomMois)}'
                      ' · ${jour.nomJourSemaine}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    // Date GREGORIENNE DU JOUR BIBLIQUE COURANT — via
                    // jour.dateGregorienne (PAS DateTime.now()) : bascule
                    // au coucher du soleil, comme l'écran Accueil
                    // (« correspond au ${dateJourMoisFrancais(jour.dateGregorienne)} »).
                    Text(
                      dateLongueFrancais(jour.dateGregorienne),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.62),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Jour ${jour.jourDeAnnee}/364'
                      ' · Année ${etat.anneeBiblique?.libelle ?? ''}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.55),
                        fontSize: 11,
                      ),
                    ),
                    if (jour.estShabbat) ...[
                      const SizedBox(height: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.orSolaire
                              .withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: AppColors.orSolaire
                                  .withValues(alpha: 0.6)),
                        ),
                        child: const Text(
                          'Shabbat — du coucher au coucher',
                          style: TextStyle(
                            color: AppColors.orSolaire,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ] else
                    // Région polaire (calcul solaire impossible) : repli
                    // sur la date civile — l'indisponibilité du cycle
                    // solaire reste signalée ailleurs (§9.4).
                    Text(
                      dateLongueFrancais(maintenant),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 12.5,
                      ),
                    ),
                  const SizedBox(height: 18),
                  // ── RÉPÉTITION +5 MIN — l'alarme retentit à nouveau 5
                  //    minutes plus tard (demande utilisateur v1.0.18) ──
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 34),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.snooze_rounded, size: 24),
                        label: const Text(
                          'Répéter dans 5 minutes',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.orVif,
                          side: BorderSide(
                              color:
                                  AppColors.orSolaire.withValues(alpha: 0.6),
                              width: 1.4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _repetir,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  // ── GLISSER VERS LE HAUT POUR ARRÊTER — texte stylé +
                  //    flèche (PAS un bouton — demande utilisateur v1.0.22) ──
                  _GlissiereArret(pulsation: _pulsation, onArreter: _arreter),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Badge supérieur : « ALARME EN COURS » + ondes qui vibrent.
  Widget _badge() {    return AnimatedBuilder(
      animation: _pulsation,
      builder: (context, enfant) {
        final p = _pulsation.value;
        return Opacity(
          opacity: 0.72 + 0.28 * (1 - p),
          child: Transform.scale(scale: 1.0 + 0.06 * (1 - p), child: enfant),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.42),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: AppColors.orSolaire.withValues(alpha: 0.7)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.notifications_active,
                color: AppColors.orSolaire, size: 19),
            const SizedBox(width: 9),
            const Text(
              'ALARME EN COURS',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 13,
                letterSpacing: 2.2,
              ),
            ),
            const SizedBox(width: 9),
            const Icon(Icons.vibration,
                color: AppColors.orSolaire, size: 19),
          ],
        ),
      ),
    );
  }

  String _2(int n) => n.toString().padLeft(2, '0');
}

/// Icône Lucide OFFICIELLE « alarm-clock » (lucide.dev) — INLINE dans le
/// projet. Le package pub `lucide_icons` 0.257.0 étend `IconData`, devenu
/// classe finale dans Flutter récent : il ne compile plus. La police
/// Lucide officielle est embarquée en asset (assets/fonts/lucide.ttf) et
/// le codepoint 0xf106 est celui du package d'origine — même icône, même
/// rendu, sans dépendance externe.
const IconData iconeAlarmeLucide = IconData(0xf106, fontFamily: 'Lucide');

/// PETITE ICÔNE LUCIDE « alarm-clock » pulsante — réduite (44 px) et
/// placée près du badge « alarme en cours » (demande utilisateur v1.0.22 :
/// « réduis la taille de l'icône lucide et pousse-la en haut au niveau du
/// badge afin que ça ne soit pas superposé » à l'horloge analogique).
/// Léger pendule (±3°) + halo doré doux au rythme de la sonnerie.
class _IconeLucideCompacte extends StatelessWidget {
  const _IconeLucideCompacte({required this.pulsation});

  /// 0→1→0 (1,2 s) : pilote le halo et le pendule.
  final Animation<double> pulsation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulsation,
      builder: (context, _) {
        final p = pulsation.value;
        return Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.orSolaire.withValues(alpha: 0.10 + 0.08 * p),
            border: Border.all(
              color: AppColors.orSolaire
                  .withValues(alpha: 0.35 + 0.20 * p),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.orSolaire
                    .withValues(alpha: 0.12 + 0.15 * p),
                blurRadius: 14,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Transform.rotate(
            // Léger pendule (±3°) au rythme de la sonnerie.
            angle: 0.052 * math.sin(p * 2 * math.pi),
            child: const Icon(
              iconeAlarmeLucide,
              size: 24,
              color: AppColors.orSolaire,
            ),
          ),
        );
      },
    );
  }
}

/// ⭐ GLISSER VERS LE HAUT POUR ARRÊTER — demande utilisateur v1.0.22 :
/// « pas un bouton, juste un texte bien stylé avec la flèche qui va vers
/// le haut ». Le geste de glissement reste (meilleure UX qu'un simple
/// tap pour arrêter une alarme), mais visuellement c'est uniquement du
/// texte doré + une flèche animée — AUCUN conteneur-bouton, AUCUNE
/// bordure, AUCUN fond rempli. La flèche « flotte » vers le haut au
/// rythme de la pulsation de la sonnerie, le texte suit le doigt, et dès
/// que le seuil est franchi l'ensemble passe au VERT — relâcher alors
/// arrête la sonnerie native. Relâcher avant le seuil : retour doux.
class _GlissiereArret extends StatefulWidget {
  const _GlissiereArret({required this.pulsation, required this.onArreter});

  /// Pulsation commune de l'écran (0→1→0) — anime la flèche indicative.
  final Animation<double> pulsation;

  /// Arrêt complet de la sonnerie native + fermeture de l'écran.
  final Future<void> Function() onArreter;

  @override
  State<_GlissiereArret> createState() => _GlissiereArretState();
}

class _GlissiereArretState extends State<_GlissiereArret> {
  /// Base du déplacement relatif animé (hauteur visuelle du texte+flèche).
  static const double _hauteur = 56;

  /// Seuil de glissement (px vers le haut) : au-delà, relâcher arrête.
  static const double _seuil = 84;

  /// Déplacement maximal (px) — le texte ne s'envole pas hors écran.
  static const double _maxDeplacement = 150;

  double _decalage = 0;
  bool _enGlissement = false;
  bool _arretDemande = false;

  bool get _pret => _decalage <= -_seuil;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onVerticalDragStart: (_) => setState(() => _enGlissement = true),
      onVerticalDragUpdate: (details) {
        setState(() {
          // Suivi instantané du doigt, borné : jamais au-dessus du point
          // de départ, jamais à plus de [_maxDeplacement] vers le haut.
          _decalage = math.max(
            -_maxDeplacement,
            math.min(0.0, _decalage + details.delta.dy),
          );
        });
      },
      onVerticalDragEnd: (details) {
        if (_pret && !_arretDemande) {
          // Seuil franchi : la sonnerie s'arrête, l'écran se referme.
          setState(() {
            _enGlissement = false;
            _arretDemande = true;
          });
          widget.onArreter();
        } else {
          // Relâché trop tôt : retour doux à la position de départ.
          setState(() {
            _enGlissement = false;
            _decalage = 0;
          });
        }
      },
      onVerticalDragCancel: () => setState(() {
        _enGlissement = false;
        _decalage = 0;
      }),
      child: AnimatedSlide(
        // Pendant le doigt : suivi instantané (aucune latence) ; au
        // relâchement : retour animé et doux.
        duration:
            _enGlissement ? Duration.zero : const Duration(milliseconds: 240),
        curve: Curves.easeOutBack,
        offset: Offset(0, _decalage / _hauteur),
        child: AnimatedOpacity(
          duration:
              _enGlissement ? Duration.zero : const Duration(milliseconds: 240),
          opacity: _arretDemande ? 0.3 : 1.0,
          child: AnimatedBuilder(
            animation: widget.pulsation,
            builder: (context, _) {
              final p = widget.pulsation.value; // 0→1→0
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // FLÈCHE vers le haut : flotte au rythme de la sonnerie,
                  // passe au VERT dès que le seuil est franchi.
                  Transform.translate(
                    offset: Offset(0, -6 * (1 - p)),
                    child: Icon(
                      Icons.keyboard_arrow_up_rounded,
                      color: _pret
                          ? AppColors.succes
                          : AppColors.orSolaire
                              .withValues(alpha: 0.85),
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 2),
                  // TEXTE stylé — PAS un bouton (demande utilisateur
                  // v1.0.22) : juste du texte doré, centré.
                  Text(
                    'Glisser vers le haut pour arrêter',
                    style: TextStyle(
                      color: _pret
                          ? AppColors.succes
                          : Colors.white.withValues(alpha: 0.72),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// ⭐ FOND ANIMÉ « KEN BURNS » (v1.0.27) — la photo de la solennité
/// (Shabbat, fête de l'Alliance) ou du coucher du soleil professionnel
/// glisse et zoome TRÈS lentement : une image réellement animée, digne
/// d'un écran de réveil — sans GIF (demande utilisateur : « ces images-là
/// en arrière-plan animées » ; « une image professionnelle » pour le
/// coucher du soleil). Zoom 1,08 → 1,18 + dérive diagonale douce, en
/// boucle inversée — les débords (≥ 3 %) rendent la translation invisible.
class _KenBurns extends StatefulWidget {
  const _KenBurns({required this.image});

  final String image;

  @override
  State<_KenBurns> createState() => _KenBurnsState();
}

class _KenBurnsState extends State<_KenBurns>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controleur = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 22),
  )..repeat(reverse: true);

  late final Animation<double> _zoom = Tween<double>(begin: 1.08, end: 1.18)
      .animate(CurvedAnimation(parent: _controleur, curve: Curves.easeInOut));
  late final Animation<double> _deriveX = Tween<double>(begin: -0.03, end: 0.03)
      .animate(CurvedAnimation(parent: _controleur, curve: Curves.easeInOut));
  late final Animation<double> _deriveY = Tween<double>(begin: -0.02, end: 0.02)
      .animate(CurvedAnimation(parent: _controleur, curve: Curves.easeInOut));

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controleur,
      builder: (context, enfant) {
        return Transform.scale(
          scale: _zoom.value,
          child: FractionalTranslation(
            translation: Offset(_deriveX.value, _deriveY.value),
            child: enfant,
          ),
        );
      },
      child: Image.asset(
        widget.image,
        fit: BoxFit.cover,
        alignment: Alignment.center,
        gaplessPlayback: true,
      ),
    );
  }
}
