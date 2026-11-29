/// ⭐ BANDEAU FÊTE / SHABBAT EN COURS (demande utilisateur) — notification
/// permanente en haut de la page d'accueil quand une solennité est ACTIVE :
///   • image symbolique de la fête (assets/images/fetes) ;
///   • nom + durée restante (« se termine dans 6 h — au coucher ») ;
///   • VERSETS associés DÉFILANTS en continu (bande passante).
/// Le Shabbat y figure dès son entrée — AU COUCHER DU SOLEIL du vendredi —
/// le jour biblique basculant au coucher (jour.estShabbat).
library;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Un événement (fête ou Shabbat) actuellement en cours.
class EvenementFeteEnCours {
  final String nom;
  final String assetImage;
  final String dureeTexte;
  final List<String> versets;

  const EvenementFeteEnCours({
    required this.nom,
    required this.assetImage,
    required this.dureeTexte,
    required this.versets,
  });
}

/// Versets associés à chaque solennité — extraits courts des Écritures
/// (références affichées dans le bandeau défilant).
const Map<String, List<String>> _versetsParFete = {
  'shabbat': [
    'Souviens-toi du jour du repos, pour le sanctifier — Exode 20:8',
    'Le Shabbat a été fait pour l\u2019homme — Marc 2:27',
    'Tu appelleras le Shabbat un délice, la Sainte de l\u2019Éternel — Ésaïe 58:13',
  ],
  'pessah': [
    'Vous conserverez le souvenir de ce jour, et vous le célébrerez comme une fête en l\u2019honneur de l\u2019Éternel — Exode 12:14',
    'C\u2019est l\u2019agneau de la Pâque en l\u2019honneur de l\u2019Éternel — Exode 12:11',
  ],
  'matsot': [
    'Le quinzième jour de ce mois, c\u2019est la fête des pains sans levain en l\u2019honneur de l\u2019Éternel — Lévitique 23:6',
    'Pendant sept jours vous mangerez des pains sans levain — Exode 12:15',
  ],
  'reshit_katzir': [
    'Vous apporterez la gerbe des prémices de votre moisson — d\u2019après Lévitique 23:10',
    'Christ est ressuscité, prémices de ceux qui sont morts — 1 Corinthiens 15:20',
  ],
  'shavouot': [
    'Le jour de Shavouot, ils étaient tous ensemble dans le même lieu — Actes 2:1',
    'Vous compterez cinquante jours jusqu\u2019au lendemain du septième Shabbat — d\u2019après Lévitique 23:16',
  ],
  'yom_teroua': [
    'Un mémorial au son des trompettes, une sainte convocation — Lévitique 23:24',
    'Au son du shofar, le jour du retour de notre Roi — d\u2019après Psaume 98:6',
  ],
  'yom_kippour': [
    'Le dixième jour de ce septième mois : le jour des expiations ; vous humilierez vos âmes — Lévitique 23:27-28',
    'Ce jour-là on fera l\u2019expiation pour vous, afin de vous purifier — Lévitique 16:30',
  ],
  'souccot': [
    'Dans des cabanes vous habiterez sept jours — Lévitique 23:42',
    'Toutes les familles viendront se prosterner devant le Roi, à la fête des cabanes — d\u2019après Zacharie 14:16',
  ],
  'shemini_atzeret': [
    'Si quelqu\u2019un a soif, qu\u2019il vienne à moi, et qu\u2019il boive — Jean 7:37',
    'Le huitième jour, il y aura pour vous une sainte convocation — Lévitique 23:36',
  ],
  'tete_annee': [
    'C\u2019est ici la journée que l\u2019Éternel a faite : qu\u2019elle soit pour nous un jour d\u2019allégresse — Psaume 118:24',
    'Des luminaires dans l\u2019étendue… pour marquer les temps, les jours et les années — Genèse 1:14',
    'Le début des jours, le premier des mois de l\u2019année — d\u2019après Hénoch 72',
  ],
};

/// Versets d'un événement (identifiant de fête avec suffixe de jour, ou
/// 'shabbat').
List<String> versetsPourFete(String id) {
  final base = id.replaceFirst(RegExp(r'-\d+$'), '');
  for (final cle in _versetsParFete.keys) {
    if (base.startsWith(cle)) return _versetsParFete[cle]!;
  }
  return const [
    'C\u2019est ici la journée que l\u2019Éternel a faite — Psaume 118:24',
  ];
}

/// Bandeau défilant posé en haut de l'accueil quand une solennité est
/// active : image + nom + durée + versets défilants en continu.
class BandeauFeteEnCours extends StatelessWidget {
  const BandeauFeteEnCours({super.key, required this.evenement});

  final EvenementFeteEnCours evenement;

  @override
  Widget build(BuildContext context) {
    final versets = evenement.versets.isEmpty
        ? versetsPourFete('shabbat')
        : evenement.versets;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF1E293B),
            AppColors.bleuCielNuit,
          ],
        ),
        border: Border.all(color: AppColors.orSolaire.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(
            color: AppColors.orSolaire.withValues(alpha: 0.18),
            blurRadius: 14,
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Image symbolique de la solennité en cours.
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: AppColors.orSolaire.withValues(alpha: 0.75),
                      width: 1.6),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: evenement.assetImage.isNotEmpty
                      ? Image.asset(
                          evenement.assetImage,
                          fit: BoxFit.cover,
                        )
                      : const Icon(Icons.celebration_outlined,
                          color: AppColors.orSolaire, size: 26),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SOLLENNITÉ EN COURS',
                      style: TextStyle(
                        color: AppColors.orVif,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      evenement.nom,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.blanc,
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      evenement.dureeTexte,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.orPastel.withValues(alpha: 0.9),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Versets DÉFILANTS — bande passante continue.
          ClipRect(
            child: SizedBox(
              height: 18,
              child: _TexteDefilant(
                textes: versets,
                style: TextStyle(
                  color: AppColors.blanc.withValues(alpha: 0.88),
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Défilement horizontal INFINI — le texte répété glisse de droite à
/// gauche en boucle (aucun paquet externe : TextPainter mesure la largeur,
/// un contrôleur d'animation translate la rangée).
class _TexteDefilant extends StatefulWidget {
  const _TexteDefilant({required this.textes, required this.style});

  final List<String> textes;
  final TextStyle style;

  @override
  State<_TexteDefilant> createState() => _TexteDefilantState();
}

class _TexteDefilantState extends State<_TexteDefilant>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controleur;
  double _largeurContenu = 1;

  /// Un seul fil continu : tous les versets enchaînés par des séparateurs.
  String get _fil =>
      widget.textes.join('      ✦      ');

  @override
  void initState() {
    super.initState();
    _controleur = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  /// La vitesse s'adapte à la longueur : ~55 px/s, plus le fil est long
  /// plus la boucle est longue (lecture confortable).
  void _mesurer() {
    final tp = TextPainter(
      text: TextSpan(text: _fil, style: widget.style),
      textDirection: TextDirection.ltr,
    )..layout();
    final largeur = tp.width;
    if (largeur > 0 && (largeur - _largeurContenu).abs() > 1) {
      _largeurContenu = largeur;
      _controleur.duration = Duration(
        milliseconds: (largeur / 55 * 1000).round().clamp(9000, 60000),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    _mesurer();
    return AnimatedBuilder(
      animation: _controleur,
      builder: (context, _) {
        final decalage = -_controleur.value * (_largeurContenu + 60);
        return Transform.translate(
          offset: Offset(decalage, 0),
          child: Row(
            textBaseline: TextBaseline.alphabetic,
            children: [
              // Deux copies du fil : la seconde prend le relais sans jamais
              // laisser d'espace vide (boucle parfaite).
              Text(_fil, style: widget.style, maxLines: 1),
              const SizedBox(width: 60),
              Text(_fil, style: widget.style, maxLines: 1),
            ],
          ),
        );
      },
    );
  }
}
