/// ⭐ PAGE DE DÉTAIL D'UNE FÊTE (demande utilisateur) — une page
/// professionnelle ouverte au tap sur n'importe quelle carte de fête
/// (modal « Fêtes & saisons », cartes du calendrier) :
///   • photographie professionnelle réelle en pleine largeur (héros) ;
///   • nom + nom hébreu + signification, pastilles d'information ;
///   • enseignement complet en quatre cartes : l'institution dans la
///     TORAH, le SENS PROPHÉTIQUE, l'ACCOMPLISSEMENT EN YESHUA (carte
///     or, cœur messianique de la page) et VIVRE LA FÊTE aujourd'hui ;
///   • versets clés, références de la Torah.
library;

import 'package:flutter/material.dart';

import 'package:horloge_celeste_engine/horloge_celeste_engine.dart';

import '../../core/theme/app_colors.dart';
import '../../data/fetes_enseignements.dart';
import '../../data/models/formatters.dart';

/// Ouvre la page de détail d'une fête (plein écran, au-dessus du modal).
void ouvrirFeteDetail(BuildContext context, FeteBiblique fete) {
  Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => PageFeteDetail(fete: fete),
  ));
}

class PageFeteDetail extends StatelessWidget {
  const PageFeteDetail({super.key, required this.fete});

  final FeteBiblique fete;

  static const _libellesCategorie = {
    'nouvelle_annee': 'Nouvelle année',
    'convocation_sainte': 'Convocation sainte',
    'jeune': 'Jeûne solennel',
  };

  @override
  Widget build(BuildContext context) {
    final enseignement = enseignementPourFete(fete);
    final couleur = AppColors.depuisHex(fete.couleur);
    final photo = enseignement?.photo ?? '';
    final titre = enseignement?.titre ?? fete.nomFr;
    final nomHebreu =
        (enseignement?.nomHebreu.isNotEmpty ?? false) ? enseignement!.nomHebreu : (fete.nomHebrew ?? '');

    return Scaffold(
      backgroundColor: AppColors.ivoire,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _heros(context, photo, titre, nomHebreu, couleur),
          Transform.translate(
            offset: const Offset(0, -14),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Signification du nom — ligne d'ouverture.
                  if (enseignement != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        color: AppColors.blanc,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: couleur.withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        enseignement.signification,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: couleur,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  // Pastilles d'information — date, durée, travail.
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      _puce(Icons.calendar_month_rounded,
                          enseignement?.dateBiblique ??
                              fete.dateBiblique),
                      _puce(Icons.today_rounded,
                          dateCourteFrancais(fete.dateGregorienne)),
                      _puce(
                          Icons.timelapse_rounded,
                          fete.dureeJours > 1
                              ? '${fete.dureeJours} jours'
                              : '1 jour'),
                      if (fete.travailInterdit)
                        _puce(Icons.do_not_touch_rounded, 'Travail interdit'),
                      if (enseignement != null)
                        _puce(Icons.menu_book_rounded,
                            enseignement.referenceTorah),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ── Enseignement complet ──
                  if (enseignement != null) ...[
                    _section(
                      icone: Icons.menu_book_rounded,
                      couleur: couleur,
                      titre: 'Dans la Torah — l\u2019institution',
                      texte: enseignement.institution,
                    ),
                    _section(
                      icone: Icons.visibility_outlined,
                      couleur: couleur,
                      titre: 'Le sens prophétique',
                      texte: enseignement.prophetique,
                      introduction:
                          '« Les fêtes de l\u2019Éternel… ce sont là mes '
                          'temps fixés » (Lévitique 23:2) — chaque solennité '
                          'annonce, avant de commémorer.',
                    ),
                    _section(
                      icone: Icons.brightness_high_rounded,
                      couleur: AppColors.orFonce,
                      titre:
                          'L\u2019accomplissement en Yeshua',
                      texte: enseignement.accomplissement,
                      introduction:
                          'Fête prophétique — la figure devient corps : ce '
                          'que la Torah a institué, Yeshua l\u2019accomplit.',
                      special: true,
                    ),
                    _section(
                      icone: Icons.home_outlined,
                      couleur: couleur,
                      titre: 'Vivre cette fête aujourd\u2019hui',
                      texte: enseignement.vivreAujourdhui,
                    ),
                    _carteVersets(enseignement.versets),
                  ] else ...[
                    // Filet de sécurité — fête sans enseignement rédigé.
                    _section(
                      icone: Icons.menu_book_rounded,
                      couleur: couleur,
                      titre: 'La fête de l\u2019Éternel',
                      texte: fete.description,
                    ),
                  ],
                  const SizedBox(height: 6),
                  // Pied de page — fil conducteur de la page.
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(
                      '« Que ces temps fixés soient pour vous des lois '
                      'perpétuelles, dans vos générations »\n'
                      '— Lévitique 23:14, 21, 31, 41',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.grisSecondaire.withValues(alpha: 0.9),
                        fontSize: 11,
                        height: 1.5,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Héros photographique ────────────────────────────────────────────────

  Widget _heros(BuildContext context, String photo, String titre,
      String nomHebreu, Color couleur) {
    return Stack(
      children: [
        // Photographie professionnelle réelle — pleine largeur.
        Container(
          height: 300,
          width: double.infinity,
          color: AppColors.ardoiseClair,
          child: photo.isNotEmpty
              ? Image.asset(
                  photo,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _fondOrnement(couleur),
                )
              : _fondOrnement(couleur),
        ),
        // Dégradé de lisibilité — titre blanc sur la photo.
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.42, 0.78, 1.0],
                colors: [
                  Colors.black.withValues(alpha: 0.30),
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.42),
                  Colors.black.withValues(alpha: 0.78),
                ],
              ),
            ),
          ),
        ),
        // Pastille de catégorie — coin haut droit.
        Positioned(
          top: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Container(
              margin: const EdgeInsets.only(top: 10, right: 14),
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: AppColors.orVif.withValues(alpha: 0.7)),
              ),
              child: Text(
                _libellesCategorie[fete.categorie] ?? 'Temps fixé',
                style: const TextStyle(
                  color: AppColors.orVif,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ),
        ),
        // Bouton retour — coin haut gauche.
        Positioned(
          top: 0,
          left: 0,
          child: SafeArea(
            bottom: false,
            child: Container(
              margin: const EdgeInsets.only(top: 6, left: 8),
              child: Material(
                color: Colors.black.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(22),
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => Navigator.of(context).pop(),
                  child: const Padding(
                    padding: EdgeInsets.all(9),
                    child: Icon(Icons.arrow_back_rounded,
                        size: 20, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
        ),
        // Titre — en bas du héros.
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        titre,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 21,
                          height: 1.15,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    if (nomHebreu.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: Text(
                          nomHebreu,
                          style: const TextStyle(
                            color: AppColors.orVif,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                if ((enseignementPourFete(fete)?.transliteration ?? '')
                    .isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      '${enseignementPourFete(fete)!.transliteration} — fête de '
                      'l\u2019Éternel',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.86),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Fond ornement doré — substitut si la photo ne peut être chargée.
  Widget _fondOrnement(Color couleur) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            couleur.withValues(alpha: 0.55),
            AppColors.orSolaire.withValues(alpha: 0.35),
            AppColors.ardoiseClair.withValues(alpha: 0.85),
          ],
        ),
      ),
      child: Center(
        child: Icon(Icons.auto_awesome_rounded,
            size: 44, color: AppColors.orVif.withValues(alpha: 0.8)),
      ),
    );
  }

  // ─── Pastilles et cartes ─────────────────────────────────────────────────

  Widget _puce(IconData icone, String texte) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.orSolaire.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.orSolaire.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 13, color: AppColors.orFonce),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                texte,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.orFonce,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _section({
    required IconData icone,
    required Color couleur,
    required String titre,
    required String texte,
    String? introduction,
    bool special = false,
  }) =>
      Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: special
              ? AppColors.orSolaire.withValues(alpha: 0.08)
              : AppColors.blanc,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: special
                  ? AppColors.orFonce.withValues(alpha: 0.55)
                  : couleur.withValues(alpha: 0.32)),
          boxShadow: [
            BoxShadow(
              color: AppColors.ardoise.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: couleur.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icone, size: 20, color: couleur),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    titre,
                    style: TextStyle(
                      color: couleur,
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ),
            if (introduction != null) ...[
              const SizedBox(height: 10),
              Text(
                introduction,
                style: TextStyle(
                  color: AppColors.grisSecondaire,
                  fontSize: 11.5,
                  height: 1.5,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              texte,
              style: const TextStyle(
                color: AppColors.ardoise,
                fontSize: 13,
                height: 1.58,
              ),
            ),
          ],
        ),
      );

  Widget _carteVersets(List<String> versets) => Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.blanc,
          borderRadius: BorderRadius.circular(14),
          border:
              Border.all(color: AppColors.orSolaire.withValues(alpha: 0.4)),
          boxShadow: [
            BoxShadow(
              color: AppColors.ardoise.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.format_quote_rounded,
                    size: 20, color: AppColors.orFonce),
                SizedBox(width: 10),
                Text(
                  'Versets clés',
                  style: TextStyle(
                    color: AppColors.orFonce,
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final verset in versets)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.orSolaire,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        verset,
                        style: const TextStyle(
                          color: AppColors.ardoise,
                          fontSize: 12.5,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
}
