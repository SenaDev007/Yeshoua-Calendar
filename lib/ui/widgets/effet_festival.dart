/// ⭐ EFFET FESTIVAL — le VRAI décor de fête demandé par l'utilisateur
/// autour des cartes de shabbat et des fêtes de l'Alliance (page
/// calendrier) : « comme si on lançait des feux d'artifice, des rubans
/// d'ornement et du papier comme dans un festival » :
///   • FEUX D'ARTIFICE : une fusée s'élève depuis le bas de la carte avec
///     sa traînée scintillante, ÉCLATE dans un flash blanc puis une salve
///     de particules colorées qui retombent avec la gravité ;
///   • RUBANS D'ORNEMENT : guirlandes serpentines multicolores accrochées
///     en haut et en bas de la carte, couleurs qui défilent le long du
///     ruban, fanions triangulaires suspendus ;
///   • PAPIER DE FÊTE : confettis colorés qui tombent en tournoyant sur
///     toute la surface de la carte.
///
/// Rendu léger : toutes les particules sont des fonctions DÉTERMINISTES du
/// temps t (boucle parfaite de 6 s, aucune explosion coupée en fin de
/// boucle), un seul AnimationController par carte, aucune ombre floue —
/// l'effet reste fluide même sur une grille entière de cartes animées.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Décor animé de festival peint PAR-DESSUS la carte [EffetFestival.child].
class EffetFestival extends StatefulWidget {
  const EffetFestival({
    super.key,
    required this.child,
    required this.couleur,
    this.intensite = 1.0,
    this.graine = 0,
  });

  /// La carte (ou la case) déjà construite — le décor est peint par-dessus.
  final Widget child;

  /// Couleur principale du jour saint : couleur de la fête de l'Alliance,
  /// ou or solaire du shabbat.
  final Color couleur;

  /// 1.0 = grandes cartes et fiche du jour ; < 1 = petites cases de la
  /// grille mensuelle (moins de particules, même principe).
  final double intensite;

  /// Graine déterministe — décale les salves et les confettis d'une carte
  /// à l'autre pour que toute la grille n'explose pas en même temps.
  final int graine;

  @override
  State<EffetFestival> createState() => _EffetFestivalState();
}

class _EffetFestivalState extends State<EffetFestival>
    with SingleTickerProviderStateMixin {
  /// Période de la boucle : chaque mouvement (montée de fusée, ondulation
  /// des rubans, chute des confettis) est périodique sur exactement 6 s —
  /// la boucle est donc parfaitement sans à-coups.
  static const int _periodeMs = 6000;

  late final AnimationController _horloge;

  @override
  void initState() {
    super.initState();
    _horloge = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _periodeMs),
    )..repeat();
  }

  @override
  void dispose() {
    _horloge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _horloge,
      // L'enfant (la carte) n'est JAMAIS reconstruit : seul le peintre
      // festival est redessiné à chaque image.
      builder: (context, enfant) => CustomPaint(
        foregroundPainter: _PeintreFestival(
          t: _horloge.value * _periodeMs / 1000,
          couleur: widget.couleur,
          intensite: widget.intensite,
          graine: widget.graine,
        ),
        isComplex: true,
        willChange: true,
        child: enfant,
      ),
      child: widget.child,
    );
  }
}

class _PeintreFestival extends CustomPainter {
  _PeintreFestival({
    required this.t,
    required this.couleur,
    required this.intensite,
    required this.graine,
  });

  /// Temps en secondes dans la boucle de 6 s.
  final double t;
  final Color couleur;
  final double intensite;
  final int graine;

  /// Période de la boucle en secondes — identique à l'état du widget.
  static const double _periode = 6.0;

  /// FEUX D'ARTIFICE : montée de la fusée puis éclatement.
  static const double _montee = 0.45;
  static const double _explosion = 1.1;
  static const double _salve = 2.0; // une salve toutes les 2 s

  /// Palette de festival : couleurs joyeuses partagées par tous les jours
  /// saints + la couleur propre au jour (or du shabbat, couleur de fête).
  static const List<Color> _palette = [
    Color(0xFFE63946), // rouge festival
    Color(0xFFF4A261), // orange solaire
    AppColors.orVif, // or clair de la palette Horloge Céleste
    Color(0xFF2A9D8F), // vert émeraude
    Color(0xFF3B82F6), // bleu fête
    Color(0xFF8B5CF6), // violet
    Color(0xFFEC4899), // rose bonbon
  ];

  /// Petit hasard déterministe (hash GLSL) : deux graines → [0, 1[.
  /// Paramètres « num » : accepte aussi bien les indices int (i, k) que les
  /// graines double passées par les peintres.
  static double _alea(num a, num b) {
    final x = math.sin(a * 127.1 + b * 311.7) * 43758.5453;
    return x - x.floorToDouble();
  }

  @override
  void paint(Canvas canvas, Size taille) {
    if (taille.isEmpty) return; // carte pas encore mise en page
    final palette = [..._palette, couleur];
    _peindreRubans(canvas, taille, palette);
    _peindreFeuxArtifice(canvas, taille, palette);
    _peindreConfettis(canvas, taille, palette);
  }

  // ─── RUBANS D'ORNEMENT — guirlandes serpentines multicolores ──────────

  void _peindreRubans(Canvas canvas, Size taille, List<Color> palette) {
    final grand = intensite >= 0.8;
    // Grandes cartes : 2 rubans haut + 2 rubans bas.
    // Petites cases : 1 ruban haut + 1 ruban bas.
    for (final rang in grand ? const [0.0, 1.0] : const [0.0]) {
      _ruban(canvas, taille, palette, haut: true, rang: rang);
      _ruban(canvas, taille, palette, haut: false, rang: rang);
    }
    // Fanions triangulaires suspendus au ruban supérieur principal.
    if (grand) _fanions(canvas, taille, palette);
  }

  void _ruban(
    Canvas canvas,
    Size taille,
    List<Color> palette, {
    required bool haut,
    required double rang,
  }) {
    final w = taille.width;
    final h = taille.height;
    final echelle = (math.min(w, h) / 100).clamp(0.5, 1.6).toDouble();
    final amplitude =
        (2.6 + rang * 2.0) * echelle * intensite.clamp(0.5, 1.3);
    final longueurOnde = w / (1.6 + rang * 0.5);
    final base = haut ? 3.0 + rang * 5.5 : h - 3.5 - rang * 5.5;
    // Ondulation périodique : (2 + rang) cycles complets par boucle de 6 s.
    final phase = 2 * math.pi * (2 + rang) * t / _periode +
        rang * 1.9 +
        graine * 0.31;

    const segments = 24;
    final peinture = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.6, 2.3 * echelle)
      ..strokeCap = StrokeCap.round;

    Offset? precedent;
    for (var i = 0; i <= segments; i++) {
      final x = w * i / segments;
      final ondule =
          amplitude * math.sin(2 * math.pi * x / longueurOnde + phase);
      final y = haut ? base + ondule : base - ondule;
      final point = Offset(x, y);
      if (precedent != null) {
        // Les couleurs défilent le long du ruban — exactement un cycle de
        // palette par boucle → séquence sans à-coups au retour de boucle.
        final position =
            i / segments * palette.length + t / _periode * palette.length;
        final c = palette[position.floor() % palette.length];
        canvas.drawLine(
            precedent, point, peinture..color = c.withValues(alpha: 0.85));
      }
      precedent = point;
    }
  }

  /// Fanions triangulaires accrochés au ruban supérieur (grandes cartes).
  void _fanions(Canvas canvas, Size taille, List<Color> palette) {
    final w = taille.width;
    final h = taille.height;
    final echelle = (math.min(w, h) / 100).clamp(0.5, 1.6).toDouble();
    final amplitude = 2.6 * echelle * intensite;
    final longueurOnde = w / 1.6;
    // Même ondulation que le ruban de rang 0 — les fanions « pendent » à lui.
    final phase = 2 * math.pi * 2 * t / _periode + graine * 0.31;

    const nb = 7;
    final cote = math.max(4.0, 6.5 * echelle);
    for (var i = 0; i < nb; i++) {
      final x = w * (0.06 + 0.88 * i / (nb - 1));
      final ondule =
          amplitude * math.sin(2 * math.pi * x / longueurOnde + phase);
      final y = 3.0 + ondule;
      final c = palette[(i + (t / _periode * palette.length).floor()) %
          palette.length];
      final fanion = Path()
        ..moveTo(x - cote * 0.45, y)
        ..lineTo(x + cote * 0.45, y)
        ..lineTo(x, y + cote)
        ..close();
      canvas.drawPath(fanion, Paint()..color = c.withValues(alpha: 0.9));
    }
  }

  // ─── FEUX D'ARTIFICE — fusée qui monte puis salve d'étincelles ────────

  void _peindreFeuxArtifice(Canvas canvas, Size taille, List<Color> palette) {
    final w = taille.width;
    final h = taille.height;
    final echelle = (math.min(w, h) / 95).clamp(0.45, 1.8).toDouble();
    final nbSalves = intensite >= 0.8 ? 3 : 2;

    for (var k = 0; k < nbSalves; k++) {
      // Départ de la salve — décalé par la graine pour désynchroniser les
      // cartes de la grille ; périodique sur les 6 s de la boucle.
      final decale = _alea(graine + 0.7, k * 3.3) * 1.4;
      final debut = k * _salve + decale;
      // τ = temps écoulé depuis le départ, avec rebouclage : les salves
      // lancées près de la fin de boucle continuent au début de la
      // suivante → aucune explosion coupée.
      final tau = (t - debut + _periode) % _periode;
      if (tau >= _montee + _explosion) continue;

      // Point d'éclatement : réparti sur toute la surface de la carte.
      final x0 = w * (0.18 + 0.64 * _alea(graine + 1.3, k * 7.1));
      final y0 = h * (0.22 + 0.42 * _alea(graine + 2.9, k * 5.7));

      if (tau < _montee) {
        _fusee(canvas, taille, Offset(x0, y0), tau / _montee, k);
      } else {
        _salveParticules(canvas, Offset(x0, y0), tau - _montee, palette, k,
            echelle);
      }
    }
  }

  /// La fusée s'élève depuis le bas de la carte vers son point d'éclatement,
  /// avec sa traînée scintillante.
  void _fusee(Canvas canvas, Size taille, Offset cible, double progres,
      int k) {
    final h = taille.height;
    final baseY = h;
    final ease = progres * progres; // la fusée accélère en montant
    final y = baseY - (baseY - cible.dy) * ease;
    final x = cible.dx + 2.5 * math.sin(progres * 7 + k);

    canvas.drawCircle(
      Offset(x, y),
      1.8,
      Paint()
        ..color = AppColors.orVif.withValues(alpha: 0.55 + 0.45 * progres),
    );
    // Traînée : trois points qui s'atténuent derrière la fusée.
    for (var i = 1; i <= 3; i++) {
      final yTrail = y + i * 6;
      if (yTrail >= h) continue;
      canvas.drawCircle(
        Offset(x, yTrail),
        math.max(0.6, 1.4 - i * 0.3),
        Paint()
          ..color = AppColors.orVif
              .withValues(alpha: 0.35 * (1 - i / 4) * progres),
      );
    }
  }

  /// Éclatement : flash blanc initial puis particules balistiques colorées
  /// qui retombent avec la gravité en scintillant.
  void _salveParticules(Canvas canvas, Offset centre, double tau,
      List<Color> palette, int k, double echelle) {
    final nb = (8 + 10 * intensite).round();
    final gravite = 30 * echelle;
    final vitesseBase = 21 * echelle * math.max(0.6, intensite);
    const vie = _explosion;

    // Flash blanc au moment exact de l'éclatement.
    if (tau < 0.12) {
      final p = tau / 0.12;
      canvas.drawCircle(
        centre,
        2 + 7 * p * echelle,
        Paint()..color = AppColors.blanc.withValues(alpha: 0.55 * (1 - p)),
      );
    }

    for (var i = 0; i < nb; i++) {
      final angle =
          2 * math.pi * i / nb + _alea(graine + i * 1.7, k * 2.3) * 0.7;
      final vitesse =
          vitesseBase * (0.55 + 0.45 * _alea(graine + i * 2.9, k * 4.1));
      final vx = math.cos(angle) * vitesse;
      final vy = -math.sin(angle) * vitesse;
      final x = centre.dx + vx * tau;
      final y = centre.dy + vy * tau + 0.5 * gravite * tau * tau;
      // L'étincelle s'éteint en scintillant (alpha quadratique) — restant
      // est toujours dans ]0, 1] ici (la salve continue si tau ≥ vie).
      final restant = 1 - tau / vie;
      final scintille =
          0.7 + 0.3 * math.sin(2 * math.pi * (3 * tau + i * 0.8));
      final alpha = restant * restant * scintille;
      if (alpha <= 0.02) continue;
      final c = palette[(graine + k * 5 + i) % palette.length];
      canvas.drawCircle(
        Offset(x, y),
        math.max(0.9, (1.15 + 1.15 * _alea(graine + i * 3.7, k)) * echelle),
        Paint()..color = c.withValues(alpha: alpha),
      );
    }
  }

  // ─── PAPIER DE FÊTE — confettis qui tombent en tournoyant ─────────────

  void _peindreConfettis(Canvas canvas, Size taille, List<Color> palette) {
    final w = taille.width;
    final h = taille.height;
    final echelle = (math.min(w, h) / 95).clamp(0.45, 1.8).toDouble();
    final nb = (7 + 9 * intensite).round();
    final peinture = Paint();

    for (var i = 0; i < nb; i++) {
      final x0 = w * _alea(graine + 3.1, i * 1.9);
      // Chute périodique : chaque confetti traverse la carte 2 ou 3 fois
      // par boucle de 6 s → aucune coupure au retour de boucle.
      final tours = 2 + (i % 2);
      final progres =
          (t / (_periode / tours) + _alea(graine + 5.7, i * 2.7)) % 1.0;
      final y = -5 + (h + 10) * progres;
      // Balancement latéral : (1 + i % 3) ondulations par boucle.
      final balancement = (3.5 + 2.5 * _alea(graine + 7.3, i)) *
          math.sin(2 * math.pi * (1 + i % 3) * t / _periode + i * 1.3) *
          intensite.clamp(0.5, 1.3);
      final x = (x0 + balancement).clamp(2.0, math.max(2.0, w - 2.0)).toDouble();
      // Rotation périodique : (2 + i % 3) tours complets par boucle.
      final angle = 2 * math.pi * (2 + i % 3) * t / _periode + i * 2.1;
      final c = palette[(graine + i * 3) % palette.length];
      peinture.color = c.withValues(alpha: 0.8);

      final l = (4.4 + 1.8 * _alea(graine + 9.1, i)) * echelle;
      final ep = l * 0.6;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      canvas.drawRect(Offset(-l / 2, -ep / 2) & Size(l, ep), peinture);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PeintreFestival ancien) =>
      ancien.t != t ||
      ancien.couleur != couleur ||
      ancien.intensite != intensite ||
      ancien.graine != graine;
}
