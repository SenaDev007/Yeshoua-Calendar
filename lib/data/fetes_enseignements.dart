/// ⭐ ENSEIGNEMENTS DES FÊTES DE L'ÉTERNEL (demande utilisateur) — pour
/// chaque solennité du calendrier biblique de 364 jours : identification,
/// institution dans la TORAH, SENS PROPHÉTIQUE (fêtes prophétiques),
/// ACCOMPLISSEMENT EN YESHUA et VIVRE LA FÊTE aujourd'hui, plus les versets
/// clés. Alimente la page de détail professionnelle ouverte depuis le modal
/// « Fêtes & saisons » et depuis les cartes du calendrier.
///
/// Chaque entrée est reliée à la fête par sa CLÉ — même dérivation que
/// `imagePourFete` (images_fetes.dart) : identifiant du moteur sans suffixe
/// de jour ni préfixe « fete- », reconnu par préfixe (ex. matsot_1 →
/// 'matsot', shabbat-… → 'shabbat').
library;

import 'package:horloge_celeste_engine/horloge_celeste_engine.dart';

/// Un enseignement complet autour d'une fête de l'Éternel.
class EnseignementFete {
  const EnseignementFete({
    required this.cle,
    required this.titre,
    required this.nomHebreu,
    required this.transliteration,
    required this.signification,
    required this.dateBiblique,
    required this.referenceTorah,
    required this.photo,
    required this.institution,
    required this.prophetique,
    required this.accomplissement,
    required this.vivreAujourdhui,
    required this.versets,
  });

  /// Clé de rapprochement (préfixe d'identifiant du moteur).
  final String cle;

  /// Titre professionnel de la page — « Shabbat — le saint repos ».
  final String titre;

  /// Nom hébreu et translittération latine.
  final String nomHebreu;
  final String transliteration;

  /// Signification du nom hébreu (une ligne).
  final String signification;

  /// Date dans l'année biblique — « 14 Aviv, au soir ».
  final String dateBiblique;

  /// Références de la Torah qui instituent la fête.
  final String referenceTorah;

  /// Vraie photographie professionnelle (asset local).
  final String photo;

  /// §1 — L'institution dans la Torah.
  final String institution;

  /// §2 — Le sens prophétique : ce que la fête annonce.
  final String prophetique;

  /// §3 — L'accomplissement en Yeshua (lecture messianique).
  final String accomplissement;

  /// §4 — Vivre cette fête aujourd'hui.
  final String vivreAujourdhui;

  /// Versets clés — « texte — Référence ».
  final List<String> versets;
}

// ─── SHABBAT ───────────────────────────────────────────────────────────────

const EnseignementFete enseignementShabbat = EnseignementFete(
  cle: 'shabbat',
  titre: 'Shabbat — le saint repos',
  nomHebreu: 'שַׁבָּת',
  transliteration: 'Shabbat',
  signification: 'Repos, cessation — le septième jour bénit et sanctifié par '
      'l\u2019Éternel dès la création.',
  dateBiblique: 'Chaque 7ᵉ jour — du vendredi au soir au samedi au soir',
  referenceTorah: 'Genèse 2:1-3 · Exode 20:8-11 · Lévitique 23:3 · '
      'Exode 31:13-17',
  photo: 'assets/images/fetes/photos/shabbat.jpg',
  institution:
      'Dès l\u2019achèvement de la création, l\u2019Éternel bénit le '
      'septième jour et le sanctifie : seul parmi les jours, il porte une '
      'bénédiction antérieure au péché et à toute alliance. À Sinaï, le '
      'quatrième commandement l\u2019inscrit dans les Dix Paroles : six '
      'jours pour le travail, le septième est pour l\u2019Éternel. '
      'Lévitique 23 le nomme shabbat shabbaton — un repos de repos, '
      'convocation sainte où l\u2019on cesse tout travail, pour toute '
      'personne et dans toutes les demeures. Exode 31 le déclare signe '
      'perpétuel de l\u2019alliance entre l\u2019Éternel et Israël : '
      'chaque semaine rappelle que le monde appartient au Créateur et que '
      'l\u2019homme n\u2019est ni esclave du temps, ni esclave de sa '
      'production.',
  prophetique:
      'Le Shabbat annonce le repos à venir. La sagesse d\u2019Israël '
      'enseigne que l\u2019histoire humaine compte six « jours » de mille '
      'ans — six millénaires de travail sous le poids du péché — suivis '
      'du septième millénaire : le grand Shabbat du règne Messianique, '
      'ère de paix où nul ne fera plus le mal. Chaque semaine entretient '
      'cette espérance : en cessant, l\u2019homme goûte d\u2019avance ce '
      'que Dieu a préparé, et déclare par son repos que le monde n\u2019a '
      'pas été bâti par ses mains. Ésaïe appelle celui qui honore le '
      'Shabbat à trouver son délice dans l\u2019Éternel lui-même '
      '(Ésaïe 58:13-14) — un délice qui déborde le septième jour pour '
      'annoncer l\u2019éternité.',
  accomplissement:
      'Yeshua n\u2019a jamais aboli le Shabbat : il le gardait « selon sa '
      'coutume » (Luc 4:16) et enseigne : « Le Shabbat a été fait pour '
      'l\u2019homme, et non l\u2019homme pour le Shabbat ; aussi le Fils '
      'de l\u2019homme est-il maître du Shabbat » (Marc 2:27-28). Ses '
      'guérisons du septième jour rétablissent le sens vrai du jour : '
      'délivrer l\u2019homme de ses charges et restaurer la vie (Luc '
      '13:12-16). Dans sa mort même il honore pleinement le Shabbat : il '
      'expire à la veille, repose au tombeau tout le septième jour — '
      'l\u2019œuvre de rédemption achevée, il « cesse », comme Dieu avait '
      'cessé — et se lève le lendemain du Shabbat, au jour des prémices. '
      'Hébreux conclut : « Il reste donc un repos de Dieu pour le peuple '
      'de Dieu » (Hébreux 4:9) : le Shabbat hebdomadaire est l\u2019acompte '
      'du repos éternel que Yeshua ouvre à ceux qui viennent à Lui '
      '(Matthieu 11:28).',
  vivreAujourdhui:
      'Accueillir la fête au coucher du soleil du vendredi : allumer les '
      'lumières, prononcer le kiddouch sur la coupe, rompre le hallah, '
      'partager deux repas de fête et bénir les enfants. Puis cesser le '
      'travail et les écrans jusqu\u2019au coucher du samedi soir : repos '
      'de la maison, étude des Écritures, prière, marche et gratitude. On '
      'dit qu\u2019on « accueille la Reine » : le Shabbat entre comme un '
      'hôte d\u2019honneur et repart comme une bénédiction. Yeshua '
      'l\u2019affirme : ce jour est un don fait à l\u2019homme — recevez-le '
      'chaque semaine comme un avant-goût du Royaume, et non comme une '
      'charge.',
  versets: [
    'Souviens-toi du jour du repos, pour le sanctifier — Exode 20:8',
    'Le Shabbat a été fait pour l\u2019homme, et non l\u2019homme pour le '
        'Shabbat — Marc 2:27',
    'Il reste donc un repos de Dieu pour le peuple de Dieu — Hébreux 4:9',
    'Tu appelleras le Shabbat un délice, la Sainte de l\u2019Éternel '
        'glorieux — Ésaïe 58:13-14',
    'Le Fils de l\u2019homme est maître du Shabbat — Marc 2:28',
  ],
);

// ─── PESSAH ────────────────────────────────────────────────────────────────

const EnseignementFete enseignementPessah = EnseignementFete(
  cle: 'pessah',
  titre: 'Pessah — la Pâque de l\u2019Agneau',
  nomHebreu: 'פֶּסַח',
  transliteration: 'Pessah',
  signification: 'Passage, saut par-dessus — l\u2019Éternel passe par-dessus '
      'les maisons marquées du sang.',
  dateBiblique: '14 Aviv, au crépuscule',
  referenceTorah: 'Exode 12:1-28 · Lévitique 23:5 · Deutéronome 16:1-8',
  photo: 'assets/images/fetes/photos/pessah.jpg',
  institution:
      'En Égypte, l\u2019Éternel institue le premier des temps fixes : '
      '« Ce mois-ci sera pour vous le premier des mois » (Exode 12:2). Le '
      'dixième jour, chaque maison prend un agneau sans défaut ; le '
      'quatorzième au crépuscule il est immolé, son sang est posé sur les '
      'linteaux, et l\u2019Éternel « passe par-dessus » les maisons '
      'marquées pendant qu\u2019Il juge les dieux d\u2019Égypte. Le repas '
      'est codifié : agneau rôti au feu, pains sans levain, herbes '
      'amères, debout, la ceinture aux reins, le bâton en main — prêts à '
      'partir. Pessah fonde l\u2019identité d\u2019Israël : une nuit de '
      'jugement épargné, la naissance d\u2019un peuple racheté et la '
      'commande perpétuelle de raconter cette nuit aux enfants, de '
      'génération en génération.',
  prophetique:
      'L\u2019agneau de Pessah est le schéma de toute rédemption. Dès le '
      'Mont Moria, Abraham répond à Isaac : « Dieu se pourvoira lui-même '
      'l\u2019agneau » (Genèse 22:8) ; le bélier meurt à la place du fils. '
      'Les prophètes prolongent la figure : un Serviteur « comme un '
      'agneau conduit à la boucherie », blessé pour nos transgressions, '
      'par dont les meurtrissures nous sommes guéris (Ésaïe 53:5-7). '
      'Pessah est donc prophétique jusqu\u2019à l\u2019heure : à chaque '
      'génération l\u2019agneau est immolé au quatorzième jour au '
      'crépuscule, comme si toute l\u2019histoire d\u2019Israël tenait la '
      'place jusqu\u2019à ce que l\u2019Agneau vrai soit montré. Le sang '
      'd\u2019un tiers — jamais le nôtre — est la voie du salut inscrite '
      'avant la Loi elle-même.',
  accomplissement:
      'Yeshua accomplit Pessah à la lettre. Jean-Baptiste Le désigne au '
      'Jourdain : « Voici l\u2019Agneau de Dieu, qui ôte le péché du '
      'monde » (Jean 1:29). Sa dernière Cène est un seder de Pâque : les '
      'coupes et le pain deviennent mémoire de Son sang — « ceci est mon '
      'sang de l\u2019alliance » (Luc 22:19-20). Le quatorzième Aviv, à '
      'l\u2019heure où les agneaux sont immolés au Temple, Il rend Son '
      'souffle sur le bois (Jean 19:14, 31) ; rien ne Lui manque : « aucun '
      'os ne sera brisé » (Exode 12:46 ; Jean 19:36). Paul l\u2019écrit '
      'sans détour : « Yeshua, notre Pâque, a été immolé » (1 '
      'Corinthiens 5:7). Comme à Égypte, le jugement passe : non parce que '
      'la maison est juste, mais parce qu\u2019elle est marquée du sang '
      'posé par obéissance — le salut par la foi, institué une nuit et '
      'accompli une nuit.',
  vivreAujourdhui:
      'Le soir du quatorzième Aviv, la maison célèbre le seder : assiette '
      'de Pessah (zeroa, œuf, maror, harosset, karpas), les quatre coupes, '
      'les matsot couvertes, la Haggadah lue à voix haute — « comme si tu '
      'sortais toi-même d\u2019Égypte ». Les enfants cherchent le levain '
      'caché (bedikat hamets) et posent les quatre questions ; chacun '
      'relit la coupe d\u2019après-souper à l\u2019annonce de Yeshua : '
      '« ceci est mon sang ». La nuit de Pessah se vit debout, en famille, '
      'entre mémoire et espérance : on raconte, on chante le Hallel, et '
      'on se laisse dire que la délivrance n\u2019est pas un souvenir '
      'seulement — elle a un nom.',
  versets: [
    'Quand je verrai le sang, je passerai par-dessus vous — Exode 12:13',
    'Voici l\u2019Agneau de Dieu, qui ôte le péché du monde — Jean 1:29',
    'Yeshua, notre Pâque, a été immolé — 1 Corinthiens 5:7',
    'Il a été blessé pour nos transgressions… par ses meurtrissures nous '
        'sommes guéris — Ésaïe 53:5',
    'Ceci est mon corps… ceci est mon sang — Luc 22:19-20',
  ],
);

// ─── PAINS SANS LEVAIN ─────────────────────────────────────────────────────

const EnseignementFete enseignementMatsot = EnseignementFete(
  cle: 'matsot',
  titre: 'Pains sans levain — la semaine de pureté',
  nomHebreu: 'חַג הַמַּצּוֹת',
  transliteration: 'Hag HaMatsot',
  signification: 'Fête des pains sans levain — sept jours de pain de '
      'pureté, sans aucune fermentation.',
  dateBiblique: 'Du 15 au 21 Aviv — sept jours',
  referenceTorah: 'Exode 12:14-20 · Lévitique 23:6-8 · Deutéronome 16:3',
  photo: 'assets/images/fetes/photos/matsot.jpg',
  institution:
      'Dès le premier soir, Israël mange des pains sans levain pendant '
      'sept jours, car le peuple est sorti d\u2019Égypte « en hâte » '
      '(Deutéronome 16:3) — sans attendre que la pâte lève. Avant la '
      'fête, toute trace de levain (hamets) est chassée de la maison : '
      'recherche solennelle à la lampe dans la nuit du quatorzième, '
      'brûlement au matin, demeure déclarée « sans levain ». Le premier '
      'et le septième jour sont des convocations saintes, sans travail '
      'servile ; les autres jours sont « hol hamoed », des jours '
      'intermédiaires de fête. Sept jours pleins de pain d\u2019affliction '
      'et de pureté : mémorial du départ précipité et leçon durable — le '
      'pain le plus simple suffit à qui marche avec l\u2019Éternel, et la '
      'liberté achetée par le sang s\u2019entretient par la sainteté.',
  prophetique:
      'Le levain figure la fermentation du péché : invisible au début, il '
      'pénètre et lève toute la pâte (Galates 5:9). La semaine des Matsot '
      'annonce donc la sanctification — un peuple racheté par le sang de '
      'l\u2019Agneau doit aussitôt se défaire du vieux levain et vivre '
      'une vie nouvelle. Sept jours comme sept étapes de séparation : ce '
      'que l\u2019Éternel a sorti d\u2019Égypte en une nuit, Il le purifie '
      'dans le temps, jour après jour. La rédemption n\u2019est pas une '
      'parenthèse : c\u2019est un départ en hâte vers la sainteté. Ésaïe '
      'annonce ce lavage : « Le Seigneur lavera la souillure des filles '
      'de Sion… par un esprit de jugement et par un esprit de destruction '
      '» (Ésaïe 4:4) — le peuple des prémices, maison sans levain.',
  accomplissement:
      'Yeshua repose au tombeau pendant les jours des Matsot : le corps du '
      'Saint ne voit pas la corruption — « tu ne permettras pas que ton '
      'Saint voie la corruption » (Psaume 16:10 ; Actes 2:27-31) — '
      'l\u2019accomplissement même du pain sans levain : un corps sans '
      'aucun levain de péché ni de décomposition. Paul lit la fête à la '
      'lettre : « Purifions-nous du vieux levain… Célébrons donc la fête, '
      'non avec du vieux levain, ni avec un levain de méchanceté et de '
      'malice, mais avec les pains sans levain de la pureté et de la '
      'vérité » (1 Corinthiens 5:8). Croire en l\u2019Agneau, c\u2019est '
      'marcher en Matsot : sept jours — et toute une vie — sur le modèle '
      'du sans-levain parfait de Yeshua, dont la table nourrit sans '
      'fermentation et dont la maison chasse ce qui lève.',
  vivreAujourdhui:
      'Avant la fête : nettoyer la maison, rechercher le levain à la '
      'lampe avec les enfants, brûler le hamets au matin du quatorzième. '
      'Pendant sept jours : tables sans levain, pain remplacé par les '
      'matsot ; premier et septième jours en convocation sainte — '
      'assemblée, repos du travail, lecture des récits de la mer (le '
      'septième jour célèbre la traversée du Yam Souf et le chant de '
      'Moïse). En famille, la semaine est l\u2019école de la pureté : ce '
      'qui lève dans la maison, on le retire ; ce qui lève dans le cœur, '
      'on le confie à l\u2019Éternel. Et chaque matin, un morceau de matsot '
      'rappelle que la vie simple suffit et que le temps des prémices est '
      'un temps lavé.',
  versets: [
    'C\u2019est en hâte que tu sortiras d\u2019Égypte… c\u2019est le pain '
        'd\u2019affliction — Deutéronome 16:3',
    'Pendant sept jours, le levain ne sera pas trouvé dans vos maisons — '
        'Exode 12:19',
    'Célébrons la fête… avec les pains sans levain de la pureté et de la '
        'vérité — 1 Corinthiens 5:8',
    'Tu ne permettras pas que ton Saint voie la corruption — Psaume 16:10',
    'Purifiez-vous du vieux levain… vous êtes une pâte nouvelle — '
        '1 Corinthiens 5:7',
  ],
);

// ─── RESHIT KATZIR ─────────────────────────────────────────────────────────

const EnseignementFete enseignementReshitKatzir = EnseignementFete(
  cle: 'reshit_katzir',
  titre: 'Reshit Katzir — la gerbe des prémices',
  nomHebreu: 'רֵאשִׁית קְצִיר',
  transliteration: 'Reshit Katzir',
  signification: 'Commencement de la moisson — la première gerbe agitée '
      'devant l\u2019Éternel au lendemain du Shabbat.',
  dateBiblique: '26 Aviv — le lendemain du Shabbat de la fête',
  referenceTorah: 'Lévitique 23:9-14 · Deutéronome 26:1-11',
  photo: 'assets/images/fetes/photos/reshit_katzir.jpg',
  institution:
      'Quand Israël entrera dans la terre, le moissonneur présente au '
      'sacrificateur la première gerbe (omer) de la moisson d\u2019orge ; '
      'le lendemain du Shabbat de la fête, la gerbe est agitée devant '
      'l\u2019Éternel, avec l\u2019agneau holocauste et l\u2019offrande de '
      'fleur de farine. Commandement limitatif remarquable : « Vous ne '
      'mangerez ni pain, ni épis rôtis, ni grains nouveaux, jusqu\u2019au '
      'jour même où vous apporterez l\u2019offrande de votre Dieu » '
      '(Lévitique 23:14). Depuis ce jour, on compte sept sabbats complets '
      '— cinquante jours — jusqu\u2019à Shavouot : c\u2019est le comptage '
      'du omer. La gerbe des prémices engage toute la moisson : ce qui '
      'commence en gerbe d\u2019orge s\u2019achève en pains de froment.',
  prophetique:
      'La gerbe agitée est le type de la résurrection : les prémices '
      'garantissent la récolte entière. Le récit d\u2019Isaac contient '
      'déjà la figure — Abraham « raisonnait que Dieu pouvait même le '
      'ressusciter des morts » (Genèse 22:5 ; Hébreux 11:19) ; Osée '
      'promet : « après deux '
      'jours il nous relèvera, au troisième jour il nous ressuscitera… et '
      'nous vivrons devant lui » (Osée 6:2) ; Jonas donne « le signe de '
      'Jonas » — trois jours dans le ventre du monstre, comme le Fils de '
      'l\u2019homme dans le cœur de la terre (Matthieu 12:40). La première '
      'gerbe montée devant l\u2019Éternel annonce le Premier-Né d\u2019entre '
      'les morts, suivi d\u2019une multitude de moissonneurs : ce que la '
      'gerbe est pour le champ, la résurrection de Yeshua l\u2019est pour '
      'les morts.',
  accomplissement:
      'Le matin du vingt-sixième Aviv — le lendemain du Shabbat de la '
      'fête, jour même de la gerbe agitée — le tombeau de Yeshua se '
      'trouve ouvert : « Il n\u2019est pas ici ; il est ressuscité ! » '
      '(Luc 24:6). Paul établit le raccord exact : « Yeshua est '
      'ressuscité des morts, il est devenu les prémices de ceux qui sont '
      'morts… chacun selon son ordre : Yeshua comme prémices, puis ceux '
      'qui appartiennent à Yeshua, lors de son avènement » (1 Corinthiens '
      '15:20-23). Le même matin, « les tombeaux s\u2019ouvrirent… et des '
      'saints ressuscités entrèrent dans la ville sainte » (Matthieu '
      '27:52-53) : les prémices montent avec la Gerbe. La moisson à venir '
      '— la résurrection des croyants — est garantie par les prémices : '
      'chaque premier jour de la semaine, la communauté célèbre de fait '
      'la gerbe agitée de son Roi.',
  vivreAujourdhui:
      'À partir du soir de Reshit Katzir, on compte publiquement les '
      'jours du omer : « aujourd\u2019hui, tel jour du omer » — cinquante '
      'jours de gratitude qui relient Pessah à Shavouot, la rédemption à '
      'l\u2019alliance. C\u2019est aussi le temps de rendre les prémices '
      'concrètes : premier temps du jour consacré à l\u2019Éternel, '
      'première part des revenus et des récoltes, récit de reconnaissance '
      '« l\u2019Éternel m\u2019a fait sortir d\u2019Égypte » (Deutéronome '
      '26:1-11). Et puisque la fête est la gerbe montée, chaque premier '
      'jour de la semaine se célèbre comme jour de résurrection : '
      'gratitude pour Yeshua relevé, espérance posée pour la moisson '
      'finale, bénédiction sur les « champs » confiés à chacun.',
  versets: [
    'Yeshua est ressuscité des morts… prémices de ceux qui sont morts — '
        '1 Corinthiens 15:20',
    'Vous ne mangerez aucun pain jusqu\u2019à l\u2019offrande de votre '
        'Dieu — Lévitique 23:14',
    'Au troisième jour il nous ressuscitera… et nous vivrons devant lui '
        '— Osée 6:2',
    'Les tombeaux s\u2019ouvrirent… et beaucoup de saints ressuscitèrent '
        '— Matthieu 27:52',
    'Le tombeau est vide… il est ressuscité, comme il l\u2019avait dit — '
        'Luc 24:6-7',
  ],
);

// ─── SHAVOUOT ──────────────────────────────────────────────────────────────

const EnseignementFete enseignementShavouot = EnseignementFete(
  cle: 'shavouot',
  titre: 'Shavouot — la Pentecôte de l\u2019alliance',
  nomHebreu: 'שָׁבוּעוֹת',
  transliteration: 'Shavouot',
  signification: 'Semaines — la fête des cinquante jours, clôture du '
      'comptage du omer.',
  dateBiblique: '50 jours après Reshit Katzir — le 15 du 3ᵉ mois',
  referenceTorah: 'Lévitique 23:15-21 · Exode 34:22 · Deutéronome 16:9-12',
  photo: 'assets/images/fetes/photos/shavouot.jpg',
  institution:
      'Depuis la gerbe des prémices, on compte sept semaines complètes : '
      'le cinquantième jour est Shavouot — « Semaines » — yom habikkourim '
      'de la moisson de froment (Exode 34:22). Deux pains cuits avec '
      'levain sont agités devant l\u2019Éternel — prémices du blé, '
      'exception unique au pain sans levain ; convocation sainte, sans '
      'travail servile, et joie partagée : « toi, ton fils, ta fille… '
      'l\u2019étranger » (Deutéronome 16:11). La tradition d\u2019Israël y '
      'lit l\u2019anniversaire du don de la Torah : au troisième mois, au '
      'Sinaï, les tonnerres, le shofar puissant et les Dix Paroles '
      'prononcées par l\u2019Éternel (Exode 19-20). Shavouot est la fête '
      'de l\u2019alliance : la rédemption de Pessah y reçoit sa '
      'constitution, comme une noce où le peuple dit « nous ferons tout '
      'ce que l\u2019Éternel a dit ».',
  prophetique:
      'Shavouot porte l\u2019espérance d\u2019une Torah intériorisée : « Je '
      'mettrai ma Torah au-dedans d\u2019eux, je l\u2019écrirai sur leur '
      'cœur » (Jérémie 31:33) ; « je vous donnerai un cœur nouveau… un '
      'esprit nouveau » (Ézéchiel 36:26). Les deux pains avec levain — '
      'exception unique — figurent les deux maisons appelées sous une '
      'seule alliance : Yehouda et Éphraïm réunis en une seule pièce de '
      'bois (Ézéchiel 37:15-22) ; l\u2019étranger convié à la joie annonce '
      'que les nations ont part à la moisson. Le livre de Ruth — la '
      'Moabite rédimée par Boaz pendant la moisson — se lit à Shavouot : '
      'l\u2019adoption de la nation étrangère par le Goël est une leçon '
      'prophétique de la fête elle-même.',
  accomplissement:
      'Cinquante jours après la résurrection — les prémices — les '
      'disciples sont réunis à Jérusalem pour Shavouot : « Ils furent '
      'tous remplis du Saint-Esprit » (Actes 2:1-4). Des langues comme de '
      'feu se posent — souvenir des langues de feu qui touchèrent le '
      'Sinaï — et la Torah est désormais écrite dans les cœurs : '
      'l\u2019alliance promise à Jérémie s\u2019ouvre au monde entier. '
      'Pierre prêche le Goël ressuscité : trois mille âmes se joignent le '
      'même jour (Actes 2:41) — don de grâce face aux trois mille morts '
      'du veau d\u2019or (Exode 32:28). Yeshua baptise de l\u2019Esprit, '
      'comme Jean l\u2019avait annoncé : Shavouot est la fête où le '
      'Messie donne le Ruach HaKodesh — la Loi du Sinaï devenue loi de '
      'liberté, célébration du cœur.',
  vivreAujourdhui:
      'La veille : nuit d\u2019étude — on veille à lire la Torah, les '
      'Psaumes et Actes 2 jusqu\u2019au matin. Le jour même (15 du 3ᵉ '
      'mois) : convocation sainte, repos du travail, deux pains posés sur '
      'la table en mémoire des prémices de froment, lecture du livre de '
      'Ruth, tables ouvertes aux étrangers. On rend grâces pour la double '
      'sève de la fête : la Torah au Sinaï et le Ruach HaKodesh au '
      'Cénacle — la Parole écrite et la Parole intériorisée. C\u2019est '
      'aussi le moment de renouveler son « oui » à l\u2019alliance : '
      'confession, engagement de marche, joie devant l\u2019Éternel — '
      'car Shavouot est une noce, pas un examen.',
  versets: [
    'Vous compterez cinquante jours… vous présenterez une nouvelle '
        'offrande à l\u2019Éternel — Lévitique 23:16',
    'Je mettrai ma Torah au-dedans d\u2019eux, je l\u2019écrirai sur leur '
        'cœur — Jérémie 31:33',
    'Ils furent tous remplis du Saint-Esprit — Actes 2:4',
    'Environ trois mille âmes se joignirent à eux ce jour-là — Actes 2:41',
    'Ton peuple est chez toi… l\u2019étranger, la veuve — Deutéronome '
        '16:11',
  ],
);

// ─── YOM TEROUA ────────────────────────────────────────────────────────────

const EnseignementFete enseignementYomTeroua = EnseignementFete(
  cle: 'yom_teroua',
  titre: 'Yom Teroua — le jour du shofar',
  nomHebreu: 'יוֹם תְּרוּעָה',
  transliteration: 'Yom Teroua',
  signification: 'Jour de sonnerie — le shofar qui réveille, rassemble, '
      'avertit et couronne le Roi.',
  dateBiblique: '1ᵉʳ jour du 7ᵉ mois',
  referenceTorah: 'Lévitique 23:23-25 · Nombres 29:1-6',
  photo: 'assets/images/fetes/photos/yom_teroua.jpg',
  institution:
      'Au premier jour du septième mois : convocation sainte, repos, « '
      'souvenir de sonnerie » (zikhron teroua) — le shofar retentit '
      'partout. Ce son n\u2019accompagne rien : il EST le commandement du '
      'jour — la teroua, sonnerie éclatante qui convoque l\u2019assemblée '
      'devant son Roi. Le septième mois ouvre la série des solennités '
      'suprêmes : dix jours de recueillement séparent le shofar de Yom '
      'Kippour. Le shofar marque aussi les nouvelles lunes, l\u2019année '
      'jubilaire (Lévitique 25:9), l\u2019alarme de guerre et le rassemblement '
      'du camp : dans le temps de l\u2019Éternel, le son précède toujours '
      'l\u2019événement. Là où les hommes civilisent le calendrier, '
      'l\u2019Éternel fait résonner le Sien — et ce jour-là, Israël est '
      'appelé à comparaître.',
  prophetique:
      'Le shofar est le son du Roi qui vient : « L\u2019Éternel sera roi '
      'sur toute la terre » (Zacharie 14:9). Les prophètes l\u2019entendent '
      'déjà : « Soufflez le shofar à Sion… car le jour de l\u2019Éternel '
      'est proche » (Joël 2:1) ; le shofar rassemble les exilés « au '
      'jubilé » (Ésaïe 27:13), réveille les dormeurs, annonce le jugement '
      'et le couronnement. Et la fête enseigne l\u2019imprévisible : la '
      'nouvelle lune du septième mois ne se proclamait qu\u2019après le '
      'témoignage des observateurs — « quant au jour et à l\u2019heure, '
      'nul ne le sait » (Matthieu 24:36). Yom Teroua tient dans un son '
      'toute l\u2019espérance d\u2019Israël : le réveil des saints, la '
      'restitution, le trône installé — un jour qui demande d\u2019être '
      'debout quand il sonne.',
  accomplissement:
      'Le retour du Messie est daté du shofar : « Le Seigneur lui-même '
      'descendra du ciel avec un cri, à la voix d\u2019un archange et au '
      'son de la trompette de Dieu ; les morts en Yeshua ressusciteront '
      'premiers… et nous serons enlevés à sa rencontre » (1 '
      'Thessaloniciens 4:16-17) ; « à la dernière trompette… les morts '
      'ressusciteront incorruptibles » (1 Corinthiens 15:52) ; « il '
      'enverra ses anges avec une grande trompette, et ils rassembleront '
      'ses élus » (Matthieu 24:31). Yeshua répond au shofar du septième '
      'mois : c\u2019est Yom Teroua qui se tient derrière toute '
      'l\u2019espérance des disciples — le réveil des saints, le '
      'rassemblement des élus, le couronnement du Roi. Vivre Yom Teroua, '
      'c\u2019est vivre tendu vers ce son : le shofar d\u2019aujourd\u2019hui '
      'précise la voix qui appellera demain.',
  vivreAujourdhui:
      'Au matin du premier jour du septième mois : sonner le shofar — '
      'teqiah, shevarim, teroua, teqiah gedolah —, convocation sainte, '
      'repos du travail, assemblée louant l\u2019Éternel Roi. Les dix '
      'jours qui suivent (« les dix jours d\u2019awe ») sont un temps '
      'd\u2019examen avant Yom Kippour : pardonner, régler les dettes, '
      'restituer, se réconcilier (Matthieu 5:23-24), examiner ses voies '
      'comme on vérifie sa route avant la comparution. On cherche le '
      'visage de l\u2019Éternel pendant qu\u2019Il se laisse trouver (Ésaïe '
      '55:6). Le shofar du matin sonne comme une main sur l\u2019épaule : '
      'Réveille-toi, celui qui dort — le temps est court, le Roi approche.',
  versets: [
    'C\u2019est un mémorial de sonnerie pour vous — Lévitique 23:24',
    'Le Seigneur descendra… au son de la trompette de Dieu — 1 '
        'Thessaloniciens 4:16-17',
    'À la dernière trompette, les morts ressusciteront incorruptibles — '
        '1 Corinthiens 15:52',
    'Soufflez le shofar à Sion… car le jour de l\u2019Éternel est proche '
        '— Joël 2:1',
    'Il enverra ses anges avec une grande trompette — Matthieu 24:31',
  ],
);

// ─── YOM KIPPOUR ───────────────────────────────────────────────────────────

const EnseignementFete enseignementYomKippour = EnseignementFete(
  cle: 'yom_kippour',
  titre: 'Yom Kippour — le jour des expiations',
  nomHebreu: 'יוֹם הַכִּפּוּרִים',
  transliteration: 'Yom HaKippourim',
  signification: 'Jour des recouvrements — le jour le plus saint de '
      'l\u2019année, celui de la purification totale.',
  dateBiblique: '10ᵉ jour du 7ᵉ mois — jeûne complet',
  referenceTorah: 'Lévitique 16 · Lévitique 23:26-32 · Nombres 29:7-11',
  photo: 'assets/images/fetes/photos/yom_kippour.jpg',
  institution:
      'Une fois l\u2019an, le Grand Prêtre entre seul dans le Saint des '
      'Saints : sang du taureau pour lui et sa maison, sang du bouc pour '
      'le peuple — l\u2019expiation du sanctuaire, du tabernacle et de '
      'l\u2019autel (Lévitique 16). Deux boucs devant l\u2019Éternel : '
      'l\u2019un pour l\u2019Éternel, l\u2019autre — pour Azazel — porteur '
      'des fautes confessées, renvoyé vivant au désert. Le jour exige '
      'l\u2019affliction des âmes et le repos complet : « c\u2019est un '
      'sabbat de repos pour vous, et vous affligerez vos âmes » '
      '(Lévitique 23:32) ; quiconque ne s\u2019afflige est retranché. '
      'Yom Kippour enseigne le sérieux du péché et la seule voie du '
      'recouvrement : le sang substitué, porté au cœur du sanctuaire par '
      'un médiateur, pour un peuple lavé « de tous ses péchés devant '
      'l\u2019Éternel ».',
  prophetique:
      'Le rituel des deux boucs pose la question du Serviteur : comment le '
      'sang versé et le porteur des fautes se rejoignent-ils ? Ésaïe 53 '
      'répond : « L\u2019Éternel a fait tomber sur lui l\u2019iniquité de '
      'nous tous » — le Serviteur est à la fois l\u2019offrande et le '
      'porteur, livré pour nos offenses et relevé pour notre '
      'justification (Romains 4:25). Daniel fixe l\u2019horizon : soixante '
      'dix semaines « pour expier l\u2019iniquité » (Daniel 9:24) — le '
      'calendrier d\u2019Israël converge vers un Kippour définitif. Et le '
      'prophète annonce la fin du chemin : une nouvelle alliance où le '
      'pardon est donné une fois pour toutes (Jérémie 31:34) — le jour où '
      'le recouvrement ne se répétera plus parce qu\u2019il sera complet.',
  accomplissement:
      'Hébreux lit Yom Kippour accompli : Yeshua, Grand Prêtre des biens '
      'à venir, « est entré une fois pour toutes dans le saint lieu, non '
      'avec le sang des boucs et des taureaux, mais avec son propre sang, '
      'et a opéré une éternelle rédemption » (Hébreux 9:11-12). Au moment '
      'où Il expire, « le voile du temple se déchira en deux, depuis le '
      'haut jusqu\u2019en bas » (Matthieu 27:51) : la voie du Saint des '
      'Saints est ouverte. Comme le bouc pour Azazel, Il « a été compté '
      'parmi les malfaiteurs » et subit le supplice hors de la porte '
      '(Hébreux 13:11-12) — « l\u2019Éternel a fait tomber sur lui '
      'l\u2019iniquité de nous tous ». Sa dernière parole scelle le jour : '
      '« C\u2019est accompli » (Jean 19:30) — l\u2019expiation n\u2019est '
      'plus annuelle : elle est éternelle.',
  vivreAujourdhui:
      'Du coucher du soleil du neuvième jour à celui du dixième : jeûne '
      'complet, eau exclue, affliction de l\u2019âme, repos du travail, '
      'convocation sainte. La journée se passe en prière : confession des '
      'péchés (vidouï), lecture de Lévitique 16, d\u2019Ésaïe 53 et des '
      'Psaumes ; on règle avant la fin du jeûne ce qui reste à régler — '
      'pardon demandé et accordé, restitutions, réconciliations — car '
      'Yeshua mesure le pardon reçu au pardon donné (Matthieu 6:14-15). '
      'Au soir, on sort lavé et scellé : le jeûne du jour rencontre sa '
      'réponse dans le « C\u2019est accompli » de l\u2019Agneau, et le '
      'cœur affligé trouve la joie du recouvrement.',
  versets: [
    'Ce jour-là, l\u2019expiation sera faite pour vous, afin de vous '
        'purifier — Lévitique 16:30',
    'Il est entré une fois pour toutes… avec son propre sang — Hébreux '
        '9:12',
    'L\u2019Éternel a fait tomber sur lui l\u2019iniquité de nous tous — '
        'Ésaïe 53:6',
    'Le voile du temple se déchira en deux — Matthieu 27:51',
    'C\u2019est accompli — Jean 19:30',
  ],
);

// ─── SOUCCOT ───────────────────────────────────────────────────────────────

const EnseignementFete enseignementSouccot = EnseignementFete(
  cle: 'souccot',
  titre: 'Souccot — la fête des tabernacles',
  nomHebreu: 'סוּכּוֹת',
  transliteration: 'Souccot',
  signification: 'Cabanes, tabernacles — sept jours sous des tentes pour '
      'se souvenir de la protection du désert.',
  dateBiblique: 'Du 15 au 21 du 7ᵉ mois — sept jours',
  referenceTorah: 'Lévitique 23:33-43 · Nombres 29:12-39 · Deutéronome '
      '16:13-17',
  photo: 'assets/images/fetes/photos/souccot.jpg',
  institution:
      '« Vous habiterez sept jours sous des cabanes ; tout citoyen '
      'd\u2019Israël habitera sous des cabanes, afin que vos générations '
      'sachent que je fis habiter les enfants d\u2019Israël sous des '
      'cabanes quand je les fis sortir d\u2019Égypte » (Lévitique 23:42-43). '
      'La soucca — toit de branches ajouré où l\u2019on voit les étoiles — '
      'est une maison fragile et joyeuse : on y mange, on y accueille, on '
      'y dort si le temps le permet. Fête de la récolte (hag haassif), '
      'elle porte les quatre espèces : palmier, myrte, saule et cédrat, '
      'tenus et agités en louange. Le premier jour est une convocation '
      'sainte sans travail servile ; les offrandes du septième mois '
      'culminent pendant ces sept jours, au point que la fête est '
      'appelée « la Fête » par excellence (1 Rois 12:32 ; Jean 7:2).',
  prophetique:
      'Souccot regarde vers le Royaume : « Les survivants des nations '
      'venues contre Jérusalem monteront chaque année pour se prosterner '
      'devant le Roi et célébrer la fête des tabernacles » (Zacharie '
      '14:16) — la seule fête imposée aux nations dans le monde à venir. '
      'Les cabanes rappellent la colonne de nuée : l\u2019Éternel qui '
      'demeure au milieu de Son camp, promesse reprise par le prophète — '
      '« mon tabernacle sera au milieu d\u2019eux » (Ézéchiel 37:27). Les '
      'sept jours figurent le septième millénaire : le grand Shabbat du '
      'monde, régné par la justice — récolte finale des nations, paix de '
      'la table commune, hospitalité universelle sous la soucca de Sion. '
      'La libation d\u2019eau et les candélabres d\u2019or du Temple '
      'poussaient déjà cette espérance vers l\u2019eau et la lumière du '
      'monde à venir.',
  accomplissement:
      '« La Parole a été faite chair, et elle a tabernaclé parmi nous » '
      '(Jean 1:14) : l\u2019incarnation est la première soucca de Dieu '
      'avec les hommes. Et c\u2019est à Souccot que Yeshua se révèle au '
      'Temple : « au dernier grand jour de la fête » — celui de la '
      'libation d\u2019eau tirée de Siloé et versée sur l\u2019autel — Il '
      's\u2019écrie : « Si quelqu\u2019un a soif, qu\u2019il vienne à moi… '
      'des fleuves d\u2019eau vivante couleront de son sein » (Jean 7:37-38) '
      '— l\u2019Esprit que ceux qui croiraient recevraient. Le lendemain '
      'matin, au moment des grands candélabres d\u2019or du parvis : « Je '
      'suis la lumière du monde » (Jean 8:12). Et la soucca fragile '
      'devient la promesse finale : « la tente de Dieu avec les hommes… '
      'Il tabernaclera avec eux » (Apocalypse 21:3) — la Fête des '
      'tabernacles accomplit jusqu\u2019à la demeure éternelle.',
  vivreAujourdhui:
      'Bâtir la soucca au soir du quatorzième, la décorer de fruits et de '
      'lanternes, y prendre ses repas sept jours — et si le climat le '
      'permet, y dormir. Premier jour : convocation sainte, repos du '
      'travail. Chaque matin des jours intermédiaires (hol hamoed) : '
      'tenir les quatre espèces et les agiter en bénédiction vers les '
      'quatre points cardinaux, vers le haut et vers le bas — le Royaume '
      'd\u2019Éternel couvre tout. Accueillir les invités : la tradition '
      'fait asseoir à chaque repas des « hôtes » d\u2019Abraham à David, '
      'et la Torah commande la joie partagée avec l\u2019étranger, la '
      'veuve (Deutéronome 16:14) — donner aux pauvres est la parure de la '
      'fête. Chaque soir, sous les étoiles de la soucca, on rend grâces '
      'pour une protection qui ne dépend pas des murs.',
  versets: [
    'Vous habiterez sept jours sous des cabanes… afin que vos générations '
        'sachent — Lévitique 23:42-43',
    'Les nations monteront chaque année… célébrer la fête des '
        'tabernacles — Zacharie 14:16',
    'La Parole a été faite chair, et elle a tabernaclé parmi nous — Jean '
        '1:14',
    'Si quelqu\u2019un a soif, qu\u2019il vienne à moi — Jean 7:37-38',
    'La tente de Dieu avec les hommes — Apocalypse 21:3',
  ],
);

// ─── SHEMINI ATZERET ───────────────────────────────────────────────────────

const EnseignementFete enseignementSheminiAtzeret = EnseignementFete(
  cle: 'shemini_atzeret',
  titre: 'Shemini Atzeret — le huitième jour',
  nomHebreu: 'שְׁמִינִי עֲצֶרֶת',
  transliteration: 'Shemini Atzeret',
  signification: 'Assemblée du huitième jour — la retenue du Roi qui garde '
      'les siens après la grande fête.',
  dateBiblique: '22ᵉ jour du 7ᵉ mois',
  referenceTorah: 'Lévitique 23:36-39 · Nombres 29:35-38 · 2 Chroniques '
      '7:8-10',
  photo: 'assets/images/fetes/photos/shemini_atzeret.jpg',
  institution:
      'Après les sept jours de Souccot : « Le huitième jour, il y aura '
      'pour vous une assemblée sainte » (Lévitique 23:36) — atseret, '
      'l\u2019assemblée de retenue. Les offrandes changent, la soucca se '
      'termine ; ce jour ne demande plus rien : il EST la demeure. La '
      'tradition l\u2019entend par la parole du Roi qui, à la clôture des '
      'fêtes, retient Son fils : « Retenez-moi encore un jour — votre '
      'départ m\u2019est pénible. » À la dédicace du Temple, Salomon '
      'renvoie le peuple au huitième jour « joyeux et le cœur réjoui pour '
      'tout le bien que l\u2019Éternel leur avait fait » (2 Chroniques '
      '7:10) : Shemini Atzeret est le jour sans exigence, où la communion '
      'n\u2019est plus festive mais simplement présente — l\u2019intimité '
      'qui reste quand la foule est repartie.',
  prophetique:
      'Le huitième jour dit ce que les sept jours ne peuvent pas dire : '
      'l\u2019éternité au-delà du temps créé. La circoncision au huitième '
      'jour, la dédicace du Temple, les premières offrandes de l\u2019octave '
      '— partout, le huit désigne le passage au-delà du sept : le monde à '
      'venir, « ce que l\u2019œil n\u2019a pas vu » (Ésaïe 64:4 ; 1 '
      'Corinthiens 2:9). Après le millénaire figuré par Souccot, Shemini '
      'Atzeret figure la nouvelle création — « un nouveau ciel et une '
      'nouvelle terre » (Ésaïe 65:17 ; Apocalypse 21:1) — où Dieu et les '
      'Siens demeurent sans fin. La prière pour la pluie prononcée ce '
      'jour annonce les eaux vivantes de l\u2019éternité : la pluie de '
      'l\u2019hiver porte la moisson, comme l\u2019Esprit porte la vie '
      'éternelle.',
  accomplissement:
      'À Shemini Atzeret, les disciples de Yeshua relisent Sa promesse : '
      '« Je vais vous préparer une place… afin que là où je suis, vous '
      'soyez aussi » (Jean 14:2-3) — le Roi qui retient les Siens au-delà '
      'du temps. Paul lit le huitième jour comme le sceau de la nouvelle '
      'création : « Si quelqu\u2019un est en Yeshua, il est une nouvelle '
      'création » (2 Corinthiens 5:17) ; la résurrection est le « '
      'huitième jour » de l\u2019homme — la naissance à '
      'l\u2019incorruptibilité (1 Corinthiens 15:53). Vivre Shemini '
      'Atzeret, c\u2019est vivre déjà l\u2019éternité : la fête n\u2019invite '
      'plus à venir, elle garde ceux qui sont arrivés — « là où je suis, '
      'vous serez aussi ».',
  vivreAujourdhui:
      'Convocation sainte le vingt-deuxième jour du septième mois, sans '
      'travail servile. La dernière nuit sous la soucca se fait nuit de '
      'joie et de gratitude avant de rentrer sous le toit permanent. On '
      'prononce la prière pour la pluie (tefillat gueshem) — les pluies '
      'de l\u2019hiver portent la moisson de l\u2019année à venir. On '
      'célèbre la joie de la Torah : la lecture annuelle s\u2019enchaîne '
      'sans interruption, dernière et première portions se répondent. Le '
      'huitième jour ferme le cycle des fêtes : on repart « joyeux et le '
      'cœur réjoui » (2 Chroniques 7:10), chargé du septième mois tout '
      'entier — et déjà tourné vers le printemps suivant.',
  versets: [
    'Le huitième jour, il y aura pour vous une assemblée sainte — '
        'Lévitique 23:36',
    'Il renvoya le peuple, joyeux et le cœur réjoui — 2 Chroniques 7:10',
    'Afin que là où je suis, vous soyez aussi — Jean 14:3',
    'Si quelqu\u2019un est en Yeshua, il est une nouvelle création — 2 '
        'Corinthiens 5:17',
    'La tente de Dieu avec les hommes… pour toujours — Apocalypse 21:3',
  ],
);

// ─── TÊTE DE L'ANNÉE ───────────────────────────────────────────────────────

const EnseignementFete enseignementTeteAnnee = EnseignementFete(
  cle: 'tete_annee',
  titre: 'Tête de l\u2019année — l\u2019ouverture du temps sacré',
  nomHebreu: 'רֹאשׁ הַשָּׁנָה',
  transliteration: 'Rosh HaShana',
  signification: 'Tête de l\u2019année — le premier jour du premier mois, '
      'au printemps, où le compte des mois reprend.',
  dateBiblique: '1 Aviv — autour de l\u2019équinoxe du printemps',
  referenceTorah: 'Exode 12:2 · Exode 13:4 · Genèse 1:14-19',
  photo: 'assets/images/fetes/photos/tete_annee.jpg',
  institution:
      '« Ce mois-ci sera pour vous le premier des mois ; il sera pour '
      'vous le premier de tous les mois de l\u2019année » (Exode 12:2). '
      'Avant même la sortie d\u2019Égypte, l\u2019Éternel reprend la tête '
      'du calendrier : l\u2019année biblique commence à 1 Aviv, autour de '
      'l\u2019équinoxe du printemps, quand « les luminaires dans '
      'l\u2019expanse du ciel » servent de signes pour les temps fixés '
      '(Genèse 1:14-19) — et le premier jour de l\u2019année de 364 jours '
      'tombe toujours au quatrième jour de la semaine, jour de la création '
      'des luminaires. À partir de cette tête tout s\u2019ordonne : douze '
      'mois de 30 jours et les quatre têtes de trimestre, '
      'quatre-vingt-douze jours par saison, cinquante-deux '
      'shabbats pleins. Le temps n\u2019est plus une chaîne : c\u2019est un '
      'sanctuaire, avec ses portes et ses seuils.',
  prophetique:
      'Les quatre têtes de trimestre — mois 1, 4, 7 et 10 — jalonnent '
      'l\u2019année comme quatre portes du temps : le peuple de '
      'l\u2019Éternel marche dans un temps structuré, jamais abandonné au '
      'hasard. Le renouveau du printemps — l\u2019orge qui lève, '
      'l\u2019agneau né, le jour qui regagne sur la nuit — est une '
      'prédication muette : l\u2019Éternel relève chaque année ce qui '
      'tombait, dès la tête de l\u2019année. L\u2019histoire aussi aura '
      'sa « tête » : Yeshua parle de la « régénération » du monde (Matthieu '
      '19:28), Pierre d\u2019un « temps de rétablissement de toutes '
      'choses » (Actes 3:21) — le calendrier de l\u2019Éternel n\u2019avance '
      'pas vers le chaos, mais vers un commencement renouvelé.',
  accomplissement:
      'Tout le calendrier prophétique s\u2019ouvre sur le premier mois : '
      'le dixième Aviv, l\u2019agneau est choisi ; le quatorzième, il est '
      'immolé ; le lendemain du Shabbat de la fête, la gerbe est agitée — '
      'tout Pessah, Matsot et Reshit Katzir, cœur de l\u2019œuvre de '
      'Yeshua, s\u2019enracine dans cette tête de l\u2019année. En Yeshua, '
      'la tête devient nouvelle création : « Si quelqu\u2019un est en '
      'Yeshua, il est une nouvelle création ; les choses anciennes sont '
      'passées ; voici, toutes choses sont devenues nouvelles » (2 '
      'Corinthiens 5:17) ; « Je suis l\u2019Alpha et l\u2019Oméga… Je '
      'fais toutes choses nouvelles » (Apocalypse 21:5-6). Entrer dans '
      'l\u2019année biblique, c\u2019est entrer dans le récit que Yeshua '
      'continue d\u2019accomplir : chaque 1 Aviv rappelle qu\u2019en Lui '
      'tout peut recommencer — et que l\u2019Éternel a pris la tête du '
      'temps pour le conduire à Son repos.',
  vivreAujourdhui:
      'Observer le printemps : l\u2019orge qui lève, '
      'l\u2019équinoxe, la proclamation de la tête de l\u2019année et '
      'l\u2019ouverture du premier mois. Consacrer la nouvelle année '
      'devant l\u2019Éternel : résolutions sanctifiées, plan de lecture '
      'des Écritures, offrandes de prémices (Exode 23:19), gratitude pour '
      'l\u2019année passée et confiance pour celle qui vient. Se souvenir '
      'que chaque trimestre s\u2019ouvre aussi (mois 4, 7 et 10) sur une '
      '« nouvelle saison » — quatre portes pour reprendre haleine. En '
      'famille, une table d\u2019ouverture : repas de fête, lecture '
      'd\u2019Exode 12, bénédiction de la maison — le temps donné par '
      'l\u2019Éternel s\u2019ouvre à Son adresse.',
  versets: [
    'Ce mois-ci sera pour vous le premier des mois — Exode 12:2',
    'Que les luminaires… servent de signes pour les temps fixés — Genèse '
        '1:14',
    'Si quelqu\u2019un est en Yeshua… toutes choses sont devenues '
        'nouvelles — 2 Corinthiens 5:17',
    'Voici, je fais toutes choses nouvelles — Apocalypse 21:5',
    'Temps de rétablissement de toutes choses — Actes 3:21',
  ],
);

// ─── TABLE DE CORRESPONDANCE ───────────────────────────────────────────────

/// Toutes les enseignements, indexés par leur clé (préfixe d'identifiant
/// du moteur : 'matsot' couvre matsot_1/matsot_7, 'souccot' couvre
/// souccot_1…, 'shabbat' couvre les ids « shabbat-… »).
const Map<String, EnseignementFete> enseignementsFetes = {
  'shabbat': enseignementShabbat,
  'pessah': enseignementPessah,
  'matsot': enseignementMatsot,
  'reshit_katzir': enseignementReshitKatzir,
  'shavouot': enseignementShavouot,
  'yom_teroua': enseignementYomTeroua,
  'yom_kippour': enseignementYomKippour,
  'souccot': enseignementSouccot,
  'shemini_atzeret': enseignementSheminiAtzeret,
  'tete_annee': enseignementTeteAnnee,
};

/// Clé de rapprochement d'une fête — même dérivation que `imagePourFete`
/// (images_fetes.dart) : on retire le suffixe de jour « -N », puis le
/// préfixe « fete- », et l'on reconnaît la clé par préfixe.
String? cleDeFete(FeteBiblique fete) {
  final base = fete.id.replaceFirst(RegExp(r'-\d+$'), '');
  final nom = base.startsWith('fete-') ? base.substring(5) : base;
  for (final cle in enseignementsFetes.keys) {
    if (nom.startsWith(cle)) return cle;
  }
  return null;
}

/// Enseignement complet d'une fête — null si la solennité n'a pas encore
/// d'enseignement rédigé.
EnseignementFete? enseignementPourFete(FeteBiblique fete) {
  final cle = cleDeFete(fete);
  return cle != null ? enseignementsFetes[cle] : null;
}
