/// ⭐ ÉCRAN ALARMES (§8, §8.5) — les alarmes spirituelles :
/// RHEMA du matin (heure réglable) et RHEMA du soir (au coucher du soleil
/// réel), PLUS les alarmes personnalisées à heure et tâche libres.
/// (La carte « Préparation du soir » a été retirée — demande utilisateur.)
///
/// Corrections apportées (demande utilisateur) :
///   • interrupteurs NETTEMENT visibles (piste et pouce colorés, même à
///     l'état inactif) — plus de bleu ciel confondu avec le fond ;
///   • chaque changement (bascule, heure, son, message) met l'interface à
///     jour IMMÉDIATEMENT — plus besoin de fermer et rouvrir l'app ;
///   • taper sur un mode de sonnerie (shofar / cloche / harpe) l'ENTEND
///     aussitôt ; « silence » et l'icône vibration PROVOQUENT une vraie
///     vibration, perceptible même téléphone en silencieux ;
///   • bouton « Tester la sonnerie » : déclenche une notification réelle
///     avec le son choisi (vérification instantanée de la chaîne complète) ;
///   • création d'alarmes PERSONNALISÉES pour n'importe quelle heure et
///     n'importe quelle tâche ;
///   • bandeau d'avertissement si les alarmes exactes ne sont pas
///     autorisées (Android 12+) avec ouverture directe des réglages.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horloge_celeste_engine/horloge_celeste_engine.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/formatters.dart';
import '../../services/alarme_native.dart';
import '../../services/apercu_sonore.dart';
import '../../services/notification_service.dart';
import '../../services/settings_store.dart';
import '../../state/alarms_controller.dart';
import '../../state/horloge_controller.dart';
import '../widgets/cartes.dart';

class AlarmesScreen extends ConsumerStatefulWidget {
  const AlarmesScreen({super.key});

  @override
  ConsumerState<AlarmesScreen> createState() => _AlarmesScreenState();
}

class _AlarmesScreenState extends ConsumerState<AlarmesScreen> {
  bool _exactAutorisees = true;

  /// STATUT D'ARMEMENT RÉEL (v1.0.24, enrichi v1.0.25) : les alarmes
  /// portées par le SYSTÈME Android (persistance native) PLUS le
  /// diagnostic système (nextAlarmClock réel + exemption batterie) —
  /// affichés pour prouver à l'utilisateur que ses alarmes sonneront
  /// application fermée, ou pour lui montrer précisément ce qui bloque.
  StatutAlarmesNatives _statut = const StatutAlarmesNatives(alarmes: []);

  @override
  void initState() {
    super.initState();
    _exactAutorisees = NotificationService.instance.exactAlarmsAutorisees;
    _chargerStatutNatif();
  }

  Future<void> _chargerStatutNatif() async {
    final statut = await AlarmeNative.statutDetaille();
    if (!mounted) return;
    setState(() => _statut = statut);
  }

  /// Libellé du statut d'armement — nombre d'alarmes portées par le
  /// système + prochaine sonnerie (occurrence quotidienne recalculée).
  String get _statutArmement {
    if (_statut.alarmes.isEmpty) {
      return 'Aucune alarme armée par le système — activez une alarme, '
          'puis vérifiez les réglages du fabricant.';
    }
    final prochaine = _prochaineArmee();
    final quand = prochaine == null
        ? ''
        : ' — prochaine : ${heureCivilFormat(prochaine)}';
    return '${_statut.alarmes.length} alarme(s) armée(s) par le système '
        'Android$quand — même application fermée.';
  }

  /// Prochaine alarme armée : pour les quotidiennes, la prochaine
  /// occurrence (l'epoch persisté est dans le passé après la sonnerie) ;
  /// pour les ponctuelles, leur instant si futur.
  DateTime? _prochaineArmee() {
    DateTime? retenue;
    final maintenant = DateTime.now();
    for (final e in _statut.alarmes) {
      final rep = (e['repHeure'] as num?)?.toInt() ?? -1;
      DateTime? c;
      if (rep >= 0) {
        final mn = (e['repMinute'] as num?)?.toInt() ?? 0;
        c = DateTime(
            maintenant.year, maintenant.month, maintenant.day, rep, mn);
        if (!c.isAfter(maintenant)) c = c.add(const Duration(days: 1));
      } else {
        final epoch = (e['epochMs'] as num?)?.toInt() ?? 0;
        if (epoch > 0) {
          final d = DateTime.fromMillisecondsSinceEpoch(epoch);
          if (d.isAfter(maintenant)) c = d;
        }
      }
      if (c != null && (retenue == null || c.isBefore(retenue))) retenue = c;
    }
    return retenue;
  }

  /// CONFIRMATION SYSTÈME (v1.0.25) — diagnostic HONNÊTE en deux lignes :
  ///   1. BATTERIE : exemption d'optimisation réelle (PowerManager) — la
  ///      cause n°1 des alarmes tuées par les surcouches constructeur ;
  ///   2. SYSTÈME : la prochaine alarme « horloge » que AlarmManager porte
  ///      réellement (nextAlarmClock) — si le système n'en porte AUCUNE,
  ///      le téléphone a annulé les alarmes armées (force-stop au balayage)
  ///      et l'utilisateur doit autoriser le démarrage automatique.
  Widget _ligneDiagnostic() {
    final lignes = <Widget>[
      Row(
        children: [
          Icon(
            _statut.batterieExemptee
                ? Icons.battery_charging_full_outlined
                : Icons.battery_alert_outlined,
            size: 14,
            color: _statut.batterieExemptee
                ? const Color(0xFF2E7D32)
                : AppColors.orFonce,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              _statut.batterieExemptee
                  ? 'Batterie : exemptée de l\'optimisation — alarmes '
                      'protégées du « nettoyage » du téléphone.'
                  : 'Batterie : RESTREINTE — les alarmes peuvent être '
                      'bloquées. Touchez « Démarrage auto / batterie » '
                      'ci-dessous puis acceptez l\'exemption.',
              style: TextStyle(
                fontSize: 11.5,
                height: 1.3,
                color: _statut.batterieExemptee
                    ? AppColors.grisSecondaire
                    : AppColors.orFonce,
                fontWeight: _statut.batterieExemptee
                    ? FontWeight.w400
                    : FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    ];

    if (_statut.alarmes.isNotEmpty) {
      String texte;
      Color couleur;
      IconData icone;
      final systemeMs = _statut.prochainSystemeMs;
      final attendue = _prochaineArmee();
      if (systemeMs <= 0) {
        // Le SYSTÈME ne porte rien : alarmes annulées par la surcouche.
        texte = 'Le système Android ne porte AUCUNE alarme — le téléphone a '
            'annulé les alarmes armées (balayage force-stop). Autorisez '
            'le « Démarrage auto » ci-dessous, puis réactivez une alarme '
            'et évitez de balayer l\'application des récents (utilisez '
            'plutôt le bouton Accueil).';
        couleur = AppColors.orFonce;
        icone = Icons.report_problem_outlined;
      } else if (attendue != null &&
          (systemeMs - attendue.millisecondsSinceEpoch).abs() <=
              const Duration(minutes: 3).inMilliseconds) {
        texte = 'Confirmée par le système Android — prochaine sonnerie '
            '${heureCivilFormat(attendue)}, même application fermée et '
            'écran verrouillé.';
        couleur = const Color(0xFF2E7D32);
        icone = Icons.check_circle_outline;
      } else {
        texte = 'Le système porte sa prochaine alarme à '
            '${heureCivilFormat(DateTime.fromMillisecondsSinceEpoch(systemeMs))} '
            '(elle peut appartenir à une autre application).';
        couleur = AppColors.grisSecondaire;
        icone = Icons.info_outline;
      }
      lignes.add(const SizedBox(height: 6));
      lignes.add(Row(
        children: [
          Icon(icone, size: 14, color: couleur),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              texte,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.3,
                color: couleur,
                fontWeight: systemeMs <= 0 ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: lignes,
    );
  }

  /// TEST RÉEL (v1.0.24) — arme une VRAIE alarme setAlarmClock dans 30 s :
  /// l'utilisateur ferme l'application (et peut verrouiller l'écran) et
  /// vérifie qu'elle sonne toute seule, exactement comme le réveil du
  /// téléphone — preuve que la chaîne native fonctionne sur SON appareil.
  Future<void> _testAlarmeReelle(BuildContext context) async {
    final cible = DateTime.now().add(const Duration(seconds: 30));
    await AlarmeNative.planifier(
      id: 899999,
      titre: 'Test d\u2019alarme réelle',
      corps: 'Cette alarme a sonné application FERMÉE — la chaîne native '
          'fonctionne sur ce téléphone. Shalom !',
      son: 'shofar',
      mode: AlarmeNative.modeAlarme,
      instant: cible,
    );
    await _chargerStatutNatif();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
          'Alarme armée pour ${heureCivilFormat(cible)} — FERMEZ maintenant '
          'l\u2019application (verrouillez même l\u2019écran) : elle doit '
          'sonner toute seule, comme le réveil du téléphone.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final etat = ref.watch(alarmsProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        CarteCeleste(
          enfant: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.notifications_active_outlined,
                      size: 17, color: AppColors.orSolaire),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Alarmes spirituelles',
                      style: TextStyle(
                        color: AppColors.ardoise,
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'TROIS rendez-vous de prière dans la journée biblique — le '
                'matin, l\u2019après-midi (Mincha) et le soir au coucher du '
                'soleil RÉEL de votre position — plus la MÉDITATION des '
                'Saintes Écritures et vos alarmes personnalisées. Comme '
                'Daniel qui priait trois fois par jour (Daniel 6:11), '
                'l\u2019Éternel est rencontré matin, après-midi et soir. '
                'Elles fonctionnent même quand l\u2019application est '
                'fermée, et vibrent même téléphone en silencieux.',
                style: const TextStyle(
                  color: AppColors.grisSecondaire,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              // ── Bandeau : alarmes exactes non autorisées (Android 12+) ──
              if (!_exactAutorisees) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.orSolaire.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: AppColors.orSolaire.withValues(alpha: 0.5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.warning_amber_rounded,
                              size: 17, color: AppColors.orFonce),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Alarmes exactes non autorisées',
                              style: TextStyle(
                                color: AppColors.orFonce,
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Vos alarmes sonneront quand même, mais avec un léger '
                        'décalage possible. Pour une précision à la seconde, '
                        'autorisez « Alarmes et rappels » dans les réglages '
                        'système, et désactivez l\u2019optimisation de '
                        'batterie pour Horloge Céleste.',
                        style: TextStyle(
                          color:
                              AppColors.grisSecondaire.withValues(alpha: 0.9),
                          fontSize: 11.5,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          icon: const Icon(Icons.open_in_new, size: 15),
                          label: const Text('Autoriser'),
                          onPressed: () async {
                            await NotificationService.instance
                                .ouvrirParametresAlarmesExactes();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        // ── FIABILITÉ DES ALARMES (v1.0.24) — demande utilisateur : « ça
        //    ne sonne que si l'application est ouverte ». Les alarmes sont
        //    armées PAR LE SYSTÈME Android (setAlarmClock — l'API des vrais
        //    réveils), réarmées chaque nuit par le code natif et reprises
        //    au redémarrage du téléphone : l'application ne doit PAS rester
        //    ouverte. Sur certaines marques le téléphone ANNULE tout au
        //    balayage des récents (force-stop) — le remède est visible ici.
        CarteCeleste(
          enfant: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    _statut.alarmes.isEmpty
                        ? Icons.report_problem_outlined
                        : Icons.verified_outlined,
                    size: 17,
                    color: _statut.alarmes.isEmpty
                        ? AppColors.orFonce
                        : AppColors.bleuCiel,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Fiabilité des alarmes',
                      style: TextStyle(
                        color: AppColors.ardoise,
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Rafraîchir le statut',
                    icon: const Icon(Icons.refresh, size: 18),
                    onPressed: _chargerStatutNatif,
                  ),
                ],
              ),
              Text(
                _statutArmement,
                style: TextStyle(
                  color: _statut.alarmes.isEmpty
                      ? AppColors.orFonce
                      : AppColors.grisSecondaire,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 8),
              // CONFIRMATION SYSTÈME RÉELLE (v1.0.25) : batterie + prochaine
              // alarme effectivement portée par AlarmManager — diagnostic
              // honnête au lieu de la seule persistance.
              _ligneDiagnostic(),
              const SizedBox(height: 6),
              Text(
                'Les alarmes sonnent comme le réveil du téléphone : armées '
                'par Android lui-même, même application fermée et écran '
                'verrouillé. Si une alarme reste muette, votre marque '
                '(Xiaomi, Honor, Samsung, Oppo…) force l\u2019arrêt de '
                'l\u2019application au balayage des récents — autorisez '
                'alors le « Démarrage automatique » et la batterie « Sans '
                'restriction » ci-dessous.',
                style: TextStyle(
                  color: AppColors.grisSecondaire.withValues(alpha: 0.9),
                  fontSize: 11.5,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.settings_suggest_outlined,
                        size: 15),
                    label: const Text('Démarrage auto / batterie'),
                    onPressed: () async {
                      await AlarmeNative.ouvrirReglagesOem();
                      try {
                        final batterie = await Permission
                            .ignoreBatteryOptimizations.status;
                        if (!batterie.isGranted) {
                          await Permission.ignoreBatteryOptimizations
                              .request();
                        }
                      } catch (_) {
                        // Appareil sans gestion d'optimisation : rien.
                      }
                    },
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.alarm_on, size: 15),
                    label: const Text('Test réel dans 30 s'),
                    onPressed: () => _testAlarmeReelle(context),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final alarme in etat.alarmes) ...[
          _carteAlarme(context, ref, alarme),
          const SizedBox(height: 10),
        ],

        // ── Alarmes PERSONNALISÉES (§8.5) ──
        TitreSection(
          'Alarmes personnalisées',
          icone: Icons.add_alarm_outlined,
        ),
        CarteCeleste(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          enfant: Row(
            children: [
              Expanded(
                child: Text(
                  'Créez une alarme pour n\u2019importe quelle heure et '
                  'n\u2019importe quelle tâche — elle sonnera chaque jour '
                  'à l\u2019heure choisie, application fermée comprise.',
                  style: TextStyle(
                    color: AppColors.grisSecondaire.withValues(alpha: 0.9),
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Ajouter'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.bleuCiel,
                  foregroundColor: AppColors.blanc,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
                onPressed: () => _dialogueNouvelleAlarme(context, ref),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (etat.personnalisees.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Aucune alarme personnalisée pour l\u2019instant.',
              style: TextStyle(
                color: AppColors.grisSecondaire.withValues(alpha: 0.8),
                fontSize: 12,
              ),
            ),
          ),
        for (final p in etat.personnalisees) ...[
          _cartePersonnalisee(context, ref, p),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  // ── Carte d'un RHEMA ──────────────────────────────────────────────────

  Widget _carteAlarme(
      BuildContext context, WidgetRef ref, AlarmeAffichee alarme) {
    final couleur = AppColors.depuisHex(alarme.couleurHex);
    final controleur = TextEditingController(text: alarme.prefs.message);
    return _fondGifAlarme(
      alarme,
      couleur,
      _contenuCarteAlarme(context, ref, alarme, couleur, controleur),
    );
  }

  /// HABILLAGE de la carte : le GIF animé de la prière posé EN FOND
  /// (demande utilisateur — même technique que la carte héro de
  /// l'accueil), couvert d'un voile blanc dégradé LÉGÈREMENT opaque qui
  /// laisse voir l'animation tout en garantissant la lisibilité parfaite
  /// des textes sombres (§11).
  Widget _fondGifAlarme(
      AlarmeAffichee alarme, Color couleur, Widget contenu) {
    final gif = alarme.gifFond;
    if (gif.isEmpty) {
      return CarteCeleste(
        bordure: alarme.prefs.activee ? couleur.withValues(alpha: 0.45) : null,
        enfant: contenu,
      );
    }
    // Voiles calibrés par GIF : les GIFs sombres (méditation, nuit)
    // reçoivent un voile plus dense en haut (zone du titre) et plus léger
    // au milieu (l'animation reste visible) ; les GIFs clairs (jour,
    // zénith) l'inverse.
    final voile = switch (alarme.type) {
      TypeAlarme.meditation || TypeAlarme.rhemaSoir =>
        const [0.88, 0.64, 0.78],
      _ => const [0.78, 0.58, 0.80],
    };
    return CarteCeleste(
      bordure: alarme.prefs.activee ? couleur.withValues(alpha: 0.45) : null,
      padding: EdgeInsets.zero,
      enfant: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Stack(
          children: [
            // ── Animation de la prière en fond plein-carton ──
            Positioned.fill(
              child: Image.asset(
                gif,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              ),
            ),
            // ── Voile dégradé : lisibilité des textes ──
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.blanc.withValues(alpha: voile[0]),
                      AppColors.blanc.withValues(alpha: voile[1]),
                      AppColors.blanc.withValues(alpha: voile[2]),
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: contenu,
            ),
          ],
        ),
      ),
    );
  }

  /// Contenu (textes et réglages) de la carte d'une alarme spirituelle.
  Widget _contenuCarteAlarme(BuildContext context, WidgetRef ref,
          AlarmeAffichee alarme, Color couleur, TextEditingController controleur) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: couleur.withValues(alpha: 0.12),
                  border: Border.all(color: couleur.withValues(alpha: 0.5)),
                ),
                child: Icon(
                  switch (alarme.type) {
                    TypeAlarme.rhemaMatin => Icons.wb_sunny_outlined,
                    TypeAlarme.rhemaApresMidi => Icons.light_mode_outlined,
                    TypeAlarme.meditation => Icons.self_improvement,
                    TypeAlarme.preparationSoir => Icons.hourglass_top_outlined,
                    TypeAlarme.rhemaSoir => Icons.nightlight_outlined,
                  },
                  color: couleur,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alarme.nom,
                      style: const TextStyle(
                        color: AppColors.ardoise,
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                    Text(
                      alarme.sousTitre,
                      style: const TextStyle(
                        color: AppColors.grisSecondaire,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // ── Interrupteur NETTEMENT visible (§8.4) : piste et
                  //    pouce colorés dès l'état inactif — plus de bleu
                  //    ciel confondu avec le fond.
                  Transform.scale(
                    scale: 1.1,
                    child: Switch(
                      value: alarme.prefs.activee,
                      onChanged: (v) =>
                          ref.read(alarmsProvider.notifier).basculer(alarme, v),
                      activeColor: couleur,
                      activeTrackColor: couleur.withValues(alpha: 0.55),
                      inactiveThumbColor: AppColors.blanc,
                      inactiveTrackColor: AppColors.grisSecondaire,
                    ),
                  ),
                  Text(
                    alarme.prefs.activee ? 'Activée' : 'Désactivée',
                    style: TextStyle(
                      color: alarme.prefs.activee
                          ? couleur
                          : AppColors.grisSecondaire,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Prochain déclenchement VIVANT (§8) — recalculé chaque minute
          // depuis l'heure réelle et le réglage de l'utilisateur ; jamais
          // une date passée (demande utilisateur v1.0.18).
          _LigneProchainDeclenchement(
            type: alarme.type,
            prefs: alarme.prefs,
            couleur: couleur,
          ),
          const SizedBox(height: 10),
          // ── Horaire réglable (§8.4) : le RHEMA du matin, la prière de
          //    l'après-midi et la méditation sonnent à l'heure choisie ;
          //    le RHEMA du soir reste ancré au coucher réel (norme
          //    biblique — jamais une heure civile figée).
          if (alarme.type == TypeAlarme.rhemaMatin ||
              alarme.type == TypeAlarme.rhemaApresMidi ||
              alarme.type == TypeAlarme.meditation)
            _ligneHeure(context, ref, alarme, couleur),
          if (alarme.type == TypeAlarme.rhemaSoir)
            _ligneHoraireSoir(context, ref, alarme, couleur),
          if (alarme.type != TypeAlarme.rhemaSoir) const SizedBox(height: 6),
          // Message personnalisé (§8.4).
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controleur,
                  maxLines: 1,
                  style: const TextStyle(fontSize: 12.5),
                  decoration: const InputDecoration(
                    hintText: 'Message personnalisé…',
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  onSubmitted: (v) {
                    ref
                        .read(alarmsProvider.notifier)
                        .changerMessage(alarme, v.trim());
                    FocusScope.of(context).unfocus();
                  },
                ),
              ),
              const SizedBox(width: 8),
              // Vibration (§8.4) — un appui PROVOQUE la vibration réelle.
              IconButton(
                tooltip: alarme.prefs.vibration
                    ? 'Vibration activée — appuyez pour la sentir'
                    : 'Vibration désactivée — appuyez pour activer',
                icon: Icon(
                  alarme.prefs.vibration
                      ? Icons.vibration
                      : Icons.phonelink_erase_outlined,
                  color: alarme.prefs.vibration
                      ? couleur
                      : AppColors.grisSecondaire,
                  size: 20,
                ),
                onPressed: () async {
                  // Aperçu immédiat : l'utilisateur SENT la vibration.
                  await ApercuiSonore.instance.vibrer();
                  await ref.read(alarmsProvider.notifier).changerPreferences(
                      alarme,
                      vibration: !alarme.prefs.vibration);
                },
              ),
              // Son (§8.4) — menu de choix avec APERÇU immédiat.
              PopupMenuButton<String>(
                tooltip:
                    'Son de l\u2019alarme — choisissez pour l\u2019entendre',
                icon: Icon(
                  Icons.music_note_outlined,
                  color: alarme.prefs.son != 'silence'
                      ? couleur
                      : AppColors.grisSecondaire,
                  size: 20,
                ),
                onSelected: (son) async {
                  // APERÇU : entendre (ou sentir) avant de valider.
                  if (son == 'silence') {
                    await ApercuiSonore.instance.stopper();
                    await ApercuiSonore.instance.vibrer();
                  } else {
                    await ApercuiSonore.instance.jouer(son);
                  }
                  await ref
                      .read(alarmsProvider.notifier)
                      .changerPreferences(alarme, son: son);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'shofar', child: Text('Shofar')),
                  PopupMenuItem(value: 'cloche', child: Text('Cloche')),
                  PopupMenuItem(value: 'harpe', child: Text('Harpe')),
                  PopupMenuItem(
                      value: 'silence',
                      child: Text('Silence (vibration seule)')),
                ],
              ),
            ],
          ),
        ],
      );

  // ── Carte d'une alarme PERSONNALISÉE (§8.5) ───────────────────────────

  Widget _cartePersonnalisee(
      BuildContext context, WidgetRef ref, PersonnaliseeAffichee alarme) {
    const couleur = AppColors.bleuCielFonce;
    return CarteCeleste(
      bordure: alarme.prefs.activee
          ? couleur.withValues(alpha: 0.45)
          : AppColors.grisSecondaire.withValues(alpha: 0.3),
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: couleur.withValues(alpha: 0.12),
                  border: Border.all(color: couleur.withValues(alpha: 0.5)),
                ),
                child: const Icon(
                    Icons.add_alarm_outlined,
                    color: AppColors.bleuCielFonce,
                    size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alarme.libelle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ardoise,
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                    Text(
                      'Quotidienne · '
                      '${_2(alarme.prefs.heure)} h ${_2(alarme.prefs.minute)} '
                      '— réglable',
                      style: const TextStyle(
                        color: AppColors.grisSecondaire,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              Transform.scale(
                scale: 1.1,
                child: Switch(
                  value: alarme.prefs.activee,
                  onChanged: (v) => ref
                      .read(alarmsProvider.notifier)
                      .basculerPersonnalisee(alarme.id, v),
                  activeColor: couleur,
                  activeTrackColor: couleur.withValues(alpha: 0.55),
                  inactiveThumbColor: AppColors.blanc,
                  inactiveTrackColor: AppColors.grisSecondaire,
                ),
              ),
              IconButton(
                tooltip: 'Supprimer cette alarme',
                icon: const Icon(Icons.delete_outline,
                    color: AppColors.grisSecondaire, size: 20),
                onPressed: () => ref
                    .read(alarmsProvider.notifier)
                    .supprimerPersonnalisee(alarme.id),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              // Heure réglable.
              TextButton.icon(
                onPressed: () async {
                  final choisi = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(
                        hour: alarme.prefs.heure, minute: alarme.prefs.minute),
                    helpText: 'Heure de l\u2019alarme',
                  );
                  if (choisi != null) {
                    await ref
                        .read(alarmsProvider.notifier)
                        .changerHeurePersonnalisee(
                            alarme.id, choisi.hour, choisi.minute);
                  }
                },
                icon: const Icon(Icons.edit_outlined, size: 14, color: couleur),
                label: Text(
                  '${_2(alarme.prefs.heure)} h ${_2(alarme.prefs.minute)}',
                  style: const TextStyle(
                    color: AppColors.ardoise,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              const Spacer(),
              // SON CHOISISSABLE (demande utilisateur v1.0.19) : le son de
              // l'alarme personnalisée n'est plus figé — le MÊME menu de
              // choix que les autres cartes : Shofar / Cloche / Harpe /
              // Silence (vibration seule). Choisir un mode l'ENTEND aussitôt
              // (ou le SENT si silence), puis l'enregistre et replanifie
              // l'alarme native avec le nouveau son.
              Text(
                _nomSon(alarme.prefs.son),
                style: const TextStyle(
                    color: AppColors.grisSecondaire, fontSize: 11.5),
              ),
              const SizedBox(width: 4),
              PopupMenuButton<String>(
                tooltip:
                    'Son de l\u2019alarme — choisissez pour l\u2019entendre',
                icon: Icon(
                  Icons.music_note_outlined,
                  color: alarme.prefs.son != 'silence'
                      ? couleur
                      : AppColors.grisSecondaire,
                  size: 20,
                ),
                onSelected: (son) async {
                  // APERÇU immédiat : entendre (ou sentir) avant de valider.
                  if (son == 'silence') {
                    await ApercuiSonore.instance.stopper();
                    await ApercuiSonore.instance.vibrer();
                  } else {
                    await ApercuiSonore.instance.jouer(son);
                  }
                  await ref
                      .read(alarmsProvider.notifier)
                      .changerSonPersonnalisee(alarme.id, son);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'shofar', child: Text('Shofar')),
                  PopupMenuItem(value: 'cloche', child: Text('Cloche')),
                  PopupMenuItem(value: 'harpe', child: Text('Harpe')),
                  PopupMenuItem(
                      value: 'silence',
                      child: Text('Silence (vibration seule)')),
                ],
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: alarme.prefs.vibration
                    ? 'Vibration activée — appuyez pour la sentir'
                    : 'Vibration désactivée',
                icon: Icon(
                  alarme.prefs.vibration
                      ? Icons.vibration
                      : Icons.phonelink_erase_outlined,
                  color: alarme.prefs.vibration
                      ? couleur
                      : AppColors.grisSecondaire,
                  size: 19,
                ),
                onPressed: () async {
                  // Sentir la vibration immédiatement puis basculer.
                  await ApercuiSonore.instance.vibrer();
                  await ref
                      .read(alarmsProvider.notifier)
                      .changerVibrationPersonnalisee(
                          alarme.id, !alarme.prefs.vibration);
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Prochain déclenchement VIVANT — recalculé chaque minute
          // depuis l'heure réelle (jamais une date passée).
          _LigneProchainDeclenchement(prefs: alarme.prefs, couleur: couleur),
        ],
      ),
    );
  }

  String _nomSon(String son) => switch (son) {
        'shofar' => 'Shofar',
        'cloche' => 'Cloche',
        'harpe' => 'Harpe',
        _ => 'Vibration seule',
      };

  // ── Dialogue de CRÉATION d'une alarme personnalisée (§8.5) ────────────

  Future<void> _dialogueNouvelleAlarme(
      BuildContext context, WidgetRef ref) async {
    final champLibelle = TextEditingController();
    var heure = TimeOfDay.now();
    var son = 'shofar';
    var vibration = true;

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialogue) => AlertDialog(
          backgroundColor: AppColors.blanc,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: AppColors.orSolaire.withValues(alpha: 0.5)),
          ),
          title: const Text(
            'Nouvelle alarme',
            style: TextStyle(
                color: AppColors.ardoise,
                fontWeight: FontWeight.w800,
                fontSize: 16),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: champLibelle,
                maxLines: 1,
                decoration: const InputDecoration(
                  hintText: 'Tâche (ex. : Prière de midi, Réveil formation…)',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.alarm_outlined,
                      size: 17, color: AppColors.bleuCiel),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Heure de sonnerie',
                        style: TextStyle(
                            color: AppColors.grisSecondaire, fontSize: 12.5)),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      final choisi = await showTimePicker(
                        context: context,
                        initialTime: heure,
                        helpText: 'Heure de sonnerie',
                      );
                      if (choisi != null) {
                        setStateDialogue(() => heure = choisi);
                      }
                    },
                    icon: const Icon(Icons.edit_outlined, size: 14),
                    label: Text('${_2(heure.hour)} h ${_2(heure.minute)}',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                children: [
                  for (final s in const [
                    ('shofar', 'Shofar'),
                    ('cloche', 'Cloche'),
                    ('harpe', 'Harpe'),
                    ('silence', 'Vibration'),
                  ])
                    ChoiceChip(
                      label: Text(s.$2, style: const TextStyle(fontSize: 11.5)),
                      selected: son == s.$1,
                      selectedColor: AppColors.bleuCiel.withValues(alpha: 0.35),
                      onSelected: (_) async {
                        setStateDialogue(() => son = s.$1);
                        // Aperçu immédiat au tap du chip.
                        if (s.$1 == 'silence') {
                          await ApercuiSonore.instance.vibrer();
                        } else {
                          await ApercuiSonore.instance.jouer(s.$1);
                        }
                      },
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.vibration,
                      size: 17, color: AppColors.bleuCiel),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Vibrer aussi',
                        style: TextStyle(
                            color: AppColors.grisSecondaire, fontSize: 12.5)),
                  ),
                  Switch(
                    value: vibration,
                    onChanged: (v) => setStateDialogue(() => vibration = v),
                    activeColor: AppColors.bleuCiel,
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Annuler'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.bleuCiel,
                foregroundColor: AppColors.blanc,
              ),
              onPressed: () async {
                // Capturé AVANT le pop : utiliser le contexte du dialogue
                // après sa fermeture lèverait « deactivated widget ».
                final messager = ScaffoldMessenger.of(context);
                Navigator.of(context).pop();
                try {
                  await ref
                      .read(alarmsProvider.notifier)
                      .ajouterPersonnalisee(
                        libelle: champLibelle.text.trim(),
                        heure: heure.hour,
                        minute: heure.minute,
                        son: son,
                        vibration: vibration,
                      );
                  messager.showSnackBar(
                    SnackBar(
                        content: Text(
                            'Alarme créée — elle sonnera chaque jour à '
                            '${_2(heure.hour)} h ${_2(heure.minute)}. Shalom !')),
                  );
                } catch (_) {
                  // L'échec est VISIBLE : plus d'alarme « perdue » qu'il
                  // fallait rouvrir l'application pour retrouver.
                  messager.showSnackBar(
                    const SnackBar(
                        content: Text(
                            'L\u2019alarme a été enregistrée, mais la '
                            'planification a échoué — elle sera reprise au '
                            'prochain démarrage.')),
                  );
                }
                await ApercuiSonore.instance.stopper();
              },
              child: const Text('Créer l\u2019alarme'),
            ),
          ],
        ),
      ),
    );
  }

  /// Ligne « Heure de sonnerie » du RHEMA du matin — ouvre le sélecteur
  /// d'heure natif et reprogramme les alarmes (§8.4).
  Widget _ligneHeure(BuildContext context, WidgetRef ref, AlarmeAffichee alarme,
          Color couleur) =>
      Row(
        children: [
          Icon(Icons.alarm_outlined, size: 16, color: couleur),
          const SizedBox(width: 7),
          // Flexible : la ligne ne déborde jamais sur les petits écrans.
          const Flexible(
            child: Text('Heure de sonnerie',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    TextStyle(color: AppColors.grisSecondaire, fontSize: 12)),
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: () async {
              final choisi = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(
                    hour: alarme.prefs.heure, minute: alarme.prefs.minute),
                helpText: switch (alarme.type) {
                  TypeAlarme.rhemaApresMidi =>
                    'Heure de la prière de l\u2019après-midi',
                  TypeAlarme.meditation => 'Heure de la méditation',
                  _ => 'Heure du RHEMA du matin',
                },
              );
              if (choisi != null) {
                await ref
                    .read(alarmsProvider.notifier)
                    .changerHeure(alarme, choisi.hour, choisi.minute);
              }
            },
            icon: Icon(Icons.edit_outlined, size: 14, color: couleur),
            label: Text(
              '${_2(alarme.prefs.heure)} h ${_2(alarme.prefs.minute)}',
              style: const TextStyle(
                color: AppColors.ardoise,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ],
      );

  // ── Ligne « Horaire du soir » RÉGLABLE (demande utilisateur v1.0.23 :
  //    « on n'arrive pas à modifier l'heure pour l'alarme du soir ») —
  //    l'alarme reste ancrée au coucher du soleil RÉEL (norme biblique
  //    §7), mais un DÉCALAGE est désormais réglable : sonner plus tôt
  //    (avant le coucher) ou plus tard (après le coucher). Le menu
  //    propose les décalages usuels et « Heure précise… » ouvre le
  //    sélecteur d'heure natif : l'heure choisie est convertie en
  //    décalage par rapport au PROCHAIN coucher réel, pour que le
  //    réglage suive les saisons au lieu d'être une heure civile figée.
  //    La ligne « Prochain déclenchement » en bas de carte reflète le
  //    changement en direct.
  Widget _ligneHoraireSoir(BuildContext context, WidgetRef ref,
          AlarmeAffichee alarme, Color couleur) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.nightlight_outlined, size: 16, color: couleur),
              const SizedBox(width: 7),
              const Flexible(
                child: Text('Horaire du soir',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: AppColors.grisSecondaire, fontSize: 12)),
              ),
              const Spacer(),
              Text(
                _libelleDecalageSoir(alarme.prefs.decalageCoucher),
                style: const TextStyle(
                  color: AppColors.ardoise,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              PopupMenuButton<Object>(
                tooltip: 'Décalage par rapport au coucher du soleil',
                onSelected: (choix) async {
                  if (choix is int) {
                    await ref
                        .read(alarmsProvider.notifier)
                        .changerDecalageSoir(alarme, choix);
                    return;
                  }
                  // « Heure précise… » : le sélecteur natif, converti en
                  // décalage par rapport au PROCHAIN coucher réel — le
                  // réglage reste valable toute l'année (suit le coucher).
                  final coucher = ref.read(horlogeProvider).prochainCoucher;
                  final choisi = await showTimePicker(
                    context: context,
                    initialTime: coucher != null
                        ? TimeOfDay.fromDateTime(coucher.add(Duration(
                            minutes: alarme.prefs.decalageCoucher)))
                        : const TimeOfDay(hour: 19, minute: 30),
                    helpText: 'Heure du RHEMA du soir',
                  );
                  if (choisi == null || coucher == null) return;
                  final decalage = ((choisi.hour * 60 + choisi.minute) -
                          (coucher.hour * 60 + coucher.minute) +
                          1440) %
                      1440;
                  // Borné à ±12 h : un DÉCALAGE du coucher du jour, pas
                  // une heure du lendemain ambiguë.
                  final borne = decalage > 720 ? decalage - 1440 : decalage;
                  await ref
                      .read(alarmsProvider.notifier)
                      .changerDecalageSoir(alarme, borne);
                },
                icon: Icon(Icons.edit_outlined, size: 14, color: couleur),
                itemBuilder: (_) => [
                  for (final d in const [
                    -60, -30, -20, -15, -10, 0, 10, 15, 20, 30, 45, 60,
                  ])
                    PopupMenuItem<Object>(value: d, child: Text(
                        _libelleDecalageSoir(d))),
                  const PopupMenuItem<Object>(
                    value: 'precis',
                    child: Text('Heure précise…'),
                  ),
                ],
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(bottom: 2),
            child: Text(
              'Sonnera au coucher du soleil réel de votre position — le '
              'décalage réglé (avant ou après) suit les saisons.',
              style: TextStyle(color: AppColors.grisSecondaire, fontSize: 11),
            ),
          ),
        ],
      );

  /// Libellé du décalage du soir : « Au coucher », « Coucher +15 min »,
  /// « Coucher −30 min », « Coucher +1 h 05 »…
  String _libelleDecalageSoir(int d) {
    if (d == 0) return 'Au coucher';
    final signe = d > 0 ? '+' : '−';
    final abs = d.abs();
    final h = abs ~/ 60;
    final mn = abs % 60;
    final corps =
        h > 0 ? '$h h ${mn.toString().padLeft(2, '0')}' : '$mn min';
    return 'Coucher $signe$corps';
  }

  // (La ligne « Avant le coucher » de l'ancienne Préparation du soir a été
  // retirée avec la carte — demande utilisateur v1.0.7.)
  // (La section « Historique des dernières notifications » a été retirée —
  // demande utilisateur v1.0.19 : « on n'en a pas besoin ».)

  String _2(int n) => n.toString().padLeft(2, '0');
}

/// ⭐ LIGNE « PROCHAIN DÉCLENCHEMENT » VIVANTE — demande utilisateur
/// v1.0.18 : « un prochain déclenchement ne peut pas être encore la date
/// précédente », « il faut que ça soit dynamique en fonction du réglage
/// de l'utilisateur lui-même ».
///
/// La ligne se recalcule CHAQUE MINUTE (battement minute du
/// horlogeProvider) depuis l'heure réelle et les RÉGLAGES de
/// l'utilisateur (heure/minute choisies) ; le RHEMA du soir suit le
/// prochain coucher du soleil RÉEL de la position. L'occurrence affichée
/// est toujours STRICTEMENT future : aujourd'hui à l'heure choisie si
/// elle n'est pas encore passée, sinon DEMAIN à la même heure — les
/// rendez-vous passés quittent automatiquement.
class _LigneProchainDeclenchement extends ConsumerWidget {
  const _LigneProchainDeclenchement({
    required this.prefs,
    required this.couleur,
    this.type,
  });

  final AlarmePrefs prefs;
  final Color couleur;

  /// Type de l'alarme spirituelle (null = alarme personnalisée —
  /// toujours à heure civile fixe choisie).
  final TypeAlarme? type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Battement MINUTE : reconstruction à chaque changement de minute —
    // le jour change aussi, donc la date affichée roule au lendemain dès
    // que l'heure choisie est passée.
    ref.watch(horlogeProvider.select((e) =>
        e.maintenant.day * 1440 +
        e.maintenant.hour * 60 +
        e.maintenant.minute));
    final coucher =
        ref.watch(horlogeProvider.select((e) => e.prochainCoucher));
    final instant = prochainInstantVivant(
      type: type,
      prefs: prefs,
      maintenant: DateTime.now(),
      prochainCoucher: coucher,
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: prefs.activee
            ? couleur.withValues(alpha: 0.07)
            : AppColors.ardoisePastel.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          Icon(
            Icons.schedule,
            size: 14,
            color: prefs.activee ? couleur : AppColors.grisSecondaire,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              !prefs.activee
                  ? 'Alarme désactivée.'
                  : instant != null
                      ? 'Prochain déclenchement : '
                          '${dateLongueFrancais(instant)} à '
                          '${heureCivilFormat(instant)}'
                      : 'Déclenchement au prochain coucher du soleil '
                          '(calcul solaire).',
              style: TextStyle(
                color: prefs.activee
                    ? AppColors.ardoise
                    : AppColors.grisSecondaire,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
