/// ⭐ ÉCRAN DE SONNERIE PLEIN ÉCRAN — demande utilisateur : « quand
/// l'alarme retentit, un écran bien designé s'affiche, comme le système
/// Android le fait ».
///
///   • FOND GIF du type d'alarme, au format mobile (9:19) :
///       matin → lever du soleil, après-midi → zénith, méditation →
///       Écritures, soir → nuit, autres → cadran générique doré ;
///   • ICÔNE LUCIDE « alarm-clock » ANIMÉE (demande utilisateur v1.0.15 :
///       l'ancienne horloge peinte n'était pas professionnelle) — pendule
///       de sonnerie + ondes concentriques, pulsés au rythme de l'alarme ;
///   • TOUTES les informations : badge « alarme en cours », type,
///       titre, message, date ;
///   • bouton ARRÊTER (et retour système) : coupe la sonnerie native
///       (flux ALARM + vibration) via SonnerieLiaison.
///
/// Le son et la vibration restent portés par le service natif
/// (AlarmeSonnerieService) — l'écran ne double jamais la sonnerie.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horloge_celeste_engine/horloge_celeste_engine.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/formatters.dart';
import '../../services/sonnerie_liaison.dart';
import '../../state/horloge_controller.dart';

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

  /// Habillage selon le type : (fond GIF, libellé, icône).
  (String, String, IconData) get _habillage => switch (widget.alarme.type) {
        TypeSonnerie.matin => (
          'assets/images/sonnerie-matin.gif',
          'RHEMA du matin',
          Icons.wb_sunny_outlined,
        ),
        TypeSonnerie.apresmidi => (
          'assets/images/sonnerie-apresmidi.gif',
          'Prière de l\u2019après-midi — Mincha',
          Icons.light_mode_outlined,
        ),
        TypeSonnerie.meditation => (
          'assets/images/sonnerie-meditation.gif',
          'Méditation des Écritures',
          Icons.self_improvement,
        ),
        TypeSonnerie.soir => (
          'assets/images/sonnerie-soir.gif',
          'RHEMA du soir',
          Icons.nightlight_outlined,
        ),
        TypeSonnerie.generique => (
          'assets/images/sonnerie-generique.gif',
          'Alarme spirituelle',
          Icons.notifications_active,
        ),
      };

  Future<void> _arreter() async {
    await SonnerieLiaison.instance.arreter();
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
    final maintenant = etat.maintenant;
    final jour = etat.jourBiblique;
    final (gif, libelle, icone) = _habillage;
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
            // ── Fond animé du type d'alarme (format mobile) ──
            Image.asset(
              gif,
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
                  const SizedBox(height: 18),
                  // ── Badge pulsant « alarme en cours » ──
                  _badge(),
                  const Spacer(),
                  // ── Icône Lucide alarm-clock animée ──
                  _IconeAlarmeLucide(pulsation: _pulsation),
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
                      '${jour.jourDuMois} ${jour.nomMois}'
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
                  const SizedBox(height: 22),
                  // ── ARRÊTER — coupe la sonnerie native ──
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 34),
                    child: SizedBox(
                      width: double.infinity,
                      height: 58,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.stop_circle_outlined,
                            size: 27),
                        label: const Text(
                          'Arrêter la sonnerie',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.orFonce,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(
                                color:
                                    AppColors.orSolaire.withValues(alpha: 0.6)),
                          ),
                        ),
                        onPressed: _arreter,
                      ),
                    ),
                  ),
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
  Widget _badge() {
    return AnimatedBuilder(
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

/// ICÔNE LUCIDE ANIMÉE de l'écran de sonnerie (demande utilisateur
/// v1.0.15 : « utilise une icône professionnelle lucide et animée ») —
/// l'icône OFFICIELLE « alarm-clock » (lucide.dev) effectue un pendule de
/// sonnerie, sur fond d'ondes concentriques et de halo doré pulsant,
/// tous synchronisés sur la pulsation commune (1,2 s aller-retour).
class _IconeAlarmeLucide extends StatelessWidget {
  const _IconeAlarmeLucide({required this.pulsation});

  /// 0→1→0 (1,2 s) : pilote le pendule, les ondes et le halo.
  final Animation<double> pulsation;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, contraintes) {
        final taille = (contraintes.maxWidth * 0.44).clamp(150.0, 200.0);
        return AnimatedBuilder(
          animation: pulsation,
          builder: (context, _) {
            final p = pulsation.value;
            // Pendule de sonnerie SINUSOÏDAL : un aller-retour complet par
            // pulsation (cadence de cloche), amplitude ±6°.
            final angle = 0.105 * math.sin(p * 2 * math.pi);
            return Stack(
              alignment: Alignment.center,
              children: [
                // Ondes concentriques qui s'éloignent (la sonnerie résonne).
                Container(
                  width: taille * (1.18 + 0.30 * p),
                  height: taille * (1.18 + 0.30 * p),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      width: 2,
                      color: AppColors.orSolaire
                          .withValues(alpha: 0.30 - 0.22 * p),
                    ),
                  ),
                ),
                Container(
                  width: taille * (1.42 + 0.42 * p),
                  height: taille * (1.42 + 0.42 * p),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      width: 1.5,
                      color: AppColors.orSolaire
                          .withValues(alpha: 0.16 - 0.13 * p),
                    ),
                  ),
                ),
                // Halo doré doux derrière l'icône.
                Container(
                  width: taille,
                  height: taille,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.orSolaire
                            .withValues(alpha: 0.16 + 0.20 * p),
                        blurRadius: 46,
                        spreadRadius: 8,
                      ),
                    ],
                  ),
                ),
                // Icône Lucide OFFICIELLE « alarm-clock », pendule animée.
                Transform.rotate(
                  angle: angle,
                  child: Icon(
                    LucideIcons.alarmClock,
                    size: taille * 0.92,
                    color: AppColors.orSolaire,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
