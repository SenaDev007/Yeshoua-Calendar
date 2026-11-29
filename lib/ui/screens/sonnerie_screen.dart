/// ⭐ ÉCRAN DE SONNERIE PLEIN ÉCRAN — demande utilisateur : « quand
/// l'alarme retentit, un écran bien designé s'affiche, comme le système
/// Android le fait ».
///
///   • FOND GIF du type d'alarme, au format mobile (9:19) :
///       matin → lever du soleil, après-midi → zénith, méditation →
///       Écritures, soir → nuit, autres → cadran générique doré ;
///   • HORLOGE ANALOGIQUE ANIMÉE qui tourne en direct (aiguilles
///       heure/minute/seconde fluides, halo pulsant au rythme de la
///       sonnerie) + heure numérique à la seconde ;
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

import '../../core/theme/app_colors.dart';
import '../../data/models/formatters.dart';
import '../../services/sonnerie_liaison.dart';

class SonnerieScreen extends StatefulWidget {
  const SonnerieScreen({super.key, required this.alarme});

  final AlarmeSonnee alarme;

  @override
  State<SonnerieScreen> createState() => _SonnerieScreenState();
}

class _SonnerieScreenState extends State<SonnerieScreen>
    with SingleTickerProviderStateMixin {
  /// Pulsation générale (badge, halo) au rythme de la sonnerie.
  late final AnimationController _pulsation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
    lowerBound: 0.0,
    upperBound: 1.0,
  )..repeat(reverse: true);

  /// Heure numérique rafraîchie à la seconde.
  late DateTime _maintenant = DateTime.now();
  Timer? _horlogeNumerique;

  @override
  void initState() {
    super.initState();
    _horlogeNumerique = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _maintenant = DateTime.now());
    });
  }

  @override
  void dispose() {
    _horlogeNumerique?.cancel();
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
                  // ── Horloge analogique animée, en direct ──
                  _HorlogeSonne(pulsation: _pulsation),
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
                  // ── Heure numérique (à la seconde) et date ──
                  Text(
                    '${_2(_maintenant.hour)}:${_2(_maintenant.minute)}:'
                    '${_2(_maintenant.second)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 46,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    dateLongueFrancais(_maintenant),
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

/// HORLOGE ANALOGIQUE ANIMÉE de l'écran de sonnerie : aiguilles en
/// mouvement réel (heure, minute, seconde FLUIDE au 60ᵉ de seconde),
/// halo doré pulsant au rythme de la sonnerie, graduations et chiffres.
class _HorlogeSonne extends StatefulWidget {
  const _HorlogeSonne({required this.pulsation});

  /// 0→1→0 (1,2 s) : donne l'intensité du halo et des ondes.
  final Animation<double> pulsation;

  @override
  State<_HorlogeSonne> createState() => _HorlogeSonneState();
}

class _HorlogeSonneState extends State<_HorlogeSonne>
    with SingleTickerProviderStateMixin {
  late final AnimationController _aiguilles = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();

  @override
  void dispose() {
    _aiguilles.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, contraintes) {
        final taille =
            (contraintes.maxWidth * 0.68).clamp(210.0, 290.0);
        return AnimatedBuilder(
          animation: Listenable.merge([_aiguilles, widget.pulsation]),
          builder: (context, _) => CustomPaint(
            size: Size.square(taille),
            painter: _CadranSonne(
              instant: DateTime.now(),
              halo: widget.pulsation.value,
            ),
          ),
        );
      },
    );
  }
}

class _CadranSonne extends CustomPainter {
  _CadranSonne({required this.instant, required this.halo});

  final DateTime instant;
  final double halo;

  static const Color or = Color(0xFFFFD68C);
  static const Color orClair = Color(0xFFFFF1CF);

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final rayon = size.width / 2;

    // Ondes concentriques qui s'éloignent (la sonnerie « résonne »).
    final ondes = Paint()
      ..style = PaintingStyle.stroke
      ..color = or.withValues(alpha: 0.28 - 0.20 * halo)
      ..strokeWidth = 3;
    canvas.drawCircle(centre, rayon + 8 + 10 * halo, ondes);
    canvas.drawCircle(centre, rayon + 22 + 14 * halo, ondes..strokeWidth = 2);

    // Halo doré pulsant derrière le cadran.
    canvas.drawCircle(
      centre,
      rayon + 4,
      Paint()
        ..color = or.withValues(alpha: 0.10 + 0.16 * halo)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    // Cadran translucide + liseré doré.
    canvas.drawCircle(centre, rayon,
        Paint()..color = Colors.white.withValues(alpha: 0.10));
    canvas.drawCircle(
      centre,
      rayon,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = or.withValues(alpha: 0.92),
    );
    canvas.drawCircle(
      centre,
      rayon - 10,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = or.withValues(alpha: 0.40),
    );

    // 12 graduations (les quarts plus longs et épaisses).
    for (var k = 0; k < 12; k++) {
      final angle = 2 * math.pi * k / 12;
      final quart = k % 3 == 0;
      final depuis = rayon * (quart ? 0.78 : 0.85);
      final jusque = rayon * 0.93;
      canvas.drawLine(
        centre +
            Offset(depuis * math.cos(angle), depuis * math.sin(angle)),
        centre +
            Offset(jusque * math.cos(angle), jusque * math.sin(angle)),
        Paint()
          ..strokeWidth = quart ? 4.5 : 2.4
          ..color = or.withValues(alpha: quart ? 0.95 : 0.55)
          ..strokeCap = StrokeCap.round,
      );
    }

    // Chiffres 12 / 3 / 6 / 9.
    for (final (valeur, dx, dy) in const [
      (12, 0.0, -0.70),
      (3, 0.70, 0.0),
      (6, 0.0, 0.70),
      (9, -0.70, 0.0),
    ]) {
      final position =
          centre + Offset(rayon * dx, rayon * dy) - const Offset(7, 9);
      TextPainter(
        text: TextSpan(
          text: '$valeur',
          style: TextStyle(
            color: orClair.withValues(alpha: 0.92),
            fontSize: rayon * 0.13,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )
        ..layout()
        ..paint(canvas, position);
    }

    // Aiguilles — heure / minute / seconde FLUIDE (bouge en direct).
    final seconde = instant.second + instant.millisecond / 1000;
    final minute = instant.minute + seconde / 60;
    final heure = (instant.hour % 12) + minute / 60;
    _aiguille(canvas, centre, rayon * 0.50, heure / 12, 9, orClair);
    _aiguille(canvas, centre, rayon * 0.72, minute / 60, 7,
        Colors.white.withValues(alpha: 0.95));
    _aiguille(canvas, centre, rayon * 0.80, seconde / 60, 3,
        const Color(0xFFFFB478), avecContrePoids: true);

    // Axe central.
    canvas.drawCircle(centre, 7, Paint()..color = or);
    canvas.drawCircle(centre, 3, Paint()..color = AppColors.ardoise);
  }

  void _aiguille(Canvas canvas, Offset centre, double longueur,
      double fraction, double largeur, Color couleur,
      {bool avecContrePoids = false}) {
    final angle = 2 * math.pi * fraction - math.pi / 2;
    final direction = Offset(math.cos(angle), math.sin(angle));
    canvas.drawLine(
      centre - direction * (avecContrePoids ? longueur * 0.16 : 0),
      centre + direction * longueur,
      Paint()
        ..strokeWidth = largeur
        ..strokeCap = StrokeCap.round
        ..color = couleur,
    );
  }

  @override
  bool shouldRepaint(covariant _CadranSonne ancien) =>
      ancien.instant != instant || ancien.halo != halo;
}
