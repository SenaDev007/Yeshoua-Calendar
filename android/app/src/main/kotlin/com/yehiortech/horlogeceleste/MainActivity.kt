package com.yehiortech.horlogeceleste

import android.app.AlarmManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.view.WindowManager
import com.yehiortech.horlogeceleste.alarme.AlarmeScheduler
import com.yehiortech.horlogeceleste.alarme.AlarmeSentinelleService
import com.yehiortech.horlogeceleste.alarme.AlarmeSonnerieService
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    /// Canal « alarmes natives » : la planification passe par
    /// AlarmManager.setAlarmClock (API officielle des réveils) — les
    /// alarmes sonnent même en veille, même en Doze, même si la
    /// permission d'alarmes exactes est refusée, même téléphone jamais
    /// rouverte (réarmement natif quotidien + reprise au boot).
    private val canalAlarmes = "horloge_celeste/alarmes"

    /// Canal « sonnerie » : l'écran de sonnerie plein écran dessiné dans
    /// Flutter. Une alarme setAlarmClock lancée par la notification plein
    /// écran arrive ICI — lancement à froid (intent de démarrage) ou app
    /// déjà ouverte (onNewIntent). Le bouton « Arrêter » descend aussi
    /// par ce canal pour couper le service de sonnerie natif.
    private val canalSonnerie = "horloge_celeste/sonnerie"
    private var canalSonnerieDart: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        preparerEcranAlarme(intent)
        // DÉCLENCHEUR PRINCIPAL v1.0.26 : l'alarme setAlarmClock ouvre CETTE
        // activity directement (schéma de l'horloge Google) — app fermée,
        // téléphone verrouillé : le système lance le processus, allume
        // l'écran et affiche ici au-dessus du verrouillage. Le traitement
        // (dédup, réarmement, service de sonnerie) part de l'activity.
        traiterDeclenchementAlarme(intent)
    }

    /** DEMANDE UTILISATEUR v1.0.18 : « lorsque le téléphone est verrouillé,
     *  l'alarme résonne, mais l'écran ne s'allume pas. Normalement, l'écran
     *  devrait s'allumer de façon automatique en affichant l'écran de
     *  l'alarme personnalisé. »
     *
     *  Lancement PAR L'ALARME uniquement (mode « alarme » porté par l'
     *  intent de la notification plein écran) : l'activité s'affiche PAR-
     *  DESSUS l'écran de verrouillage (setShowWhenLocked), l'ÉCRAN S'ALLUME
     *  automatiquement (setTurnScreenOn) et reste allumé pendant toute la
     *  sonnerie (FLAG_KEEP_SCREEN_ON — retiré à l'arrêt). Le lancement
     *  normal par l'icône de l'application n'est pas concerné. */
    private fun preparerEcranAlarme(intention: Intent?) {
        val mode = intention?.getStringExtra(AlarmeScheduler.EXTRA_MODE) ?: return
        if (mode != AlarmeScheduler.MODE_ALARME) return
        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            // Android 7.x et antérieurs : drapeaux de fenêtre historiques.
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON,
            )
        }
        // La sonnerie peut durer jusqu'à 5 minutes : l'écran reste allumé
        // tant que l'écran de sonnerie est devant — drapeau retiré à l'arrêt.
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    /** ⭐ TRAITEMENT DU DÉCLENCHEMENT D'ALARME (v1.0.26) — l'ancien flux
     *  passait par un BROADCAST d'arrière-plan (AlarmeReceiver), que les
     *  surcouches des constructeurs (Xiaomi MIUI, Infinix/Tecno, Oppo,
     *  Honor…) étouffent pour toute application « non autorisée » : rien
     *  ne sonnait application fermée. Ici le déclencheur principal
     *  setAlarmClock ouvre DIRECTEMENT cette activity — chemin privilégié
     *  des vrais réveils, jamais bloqué — et TOUT part d'ici :
     *   1. DÉDUP : si le filet de sécurité (broadcast +45 s) a déjà sonné
     *      pour cette alarme (fenêtre 5 min), ne rien refaire ;
     *   2. RÉARMEMENT : quotidienne → lendemain, ponctuelle → retirée
     *      (AlarmeScheduler.apresDeclenchement — hors Flutter) ;
     *   3. SONNERIE : AlarmeSonnerieService démarré depuis une activity AU
     *      PREMIER PLAN — aucune restriction de service d'arrière-plan ne
     *      s'applique : son flux ALARM en boucle + vibration.
     *  Une intent PÉRIMÉE (processus relancé par le système longtemps après
     *  la sonnerie des 5 minutes) est réarmée mais ne sonne JAMAIS — pas
     *  de sonnerie fantôme en rouvrant l'application. */
    private fun traiterDeclenchementAlarme(intention: Intent?) {
        if (intention?.action != AlarmeScheduler.ACTION_DECLENCHER) return
        val mode = intention.getStringExtra(AlarmeScheduler.EXTRA_MODE)
        if (mode != AlarmeScheduler.MODE_ALARME) return
        val id = intention.getIntExtra(AlarmeScheduler.EXTRA_ID, -1)
        if (id < 0) return
        val titre = intention.getStringExtra(AlarmeScheduler.EXTRA_TITRE)
            ?: "Alarme spirituelle"
        val corps = intention.getStringExtra(AlarmeScheduler.EXTRA_CORPS) ?: ""
        val son = intention.getStringExtra(AlarmeScheduler.EXTRA_SON) ?: "shofar"
        val repetitionHeure =
            intention.getIntExtra(AlarmeScheduler.EXTRA_REPETITION_HEURE, -1)
        val repetitionMinute =
            intention.getIntExtra(AlarmeScheduler.EXTRA_REPETITION_MINUTE, -1)
        val cible = intention.getLongExtra(
            AlarmeScheduler.EXTRA_HORODATAGE_CIBLE, 0L)

        // PÉRIMÉE : l'instant cible date de plus de 6 minutes (la sonnerie
        // dure au plus 5) — processus relancé bien après : réarmement seul.
        val maintenant = System.currentTimeMillis()
        val perimee = cible > 0 && maintenant - cible > 6 * 60_000L

        // DÉDUP : le filet de sécurité (broadcast +45 s) a déjà sonné pour
        // cette alarme — ne rien refaire (ni sonnerie ni double réarmement).
        if (!perimee &&
            maintenant - AlarmeScheduler.derniereSonnerie(this, id) <
            AlarmeScheduler.FENETRE_DEDUP_MS
        ) {
            return
        }

        // RÉARMEMENT / RETRAIT — même intent périmée : le lendemain est
        // armé dans tous les cas (hors Flutter, indépendant de l'app).
        AlarmeScheduler.apresDeclenchement(
            this, id, titre, corps, son, mode,
            repetitionHeure, repetitionMinute,
        )
        if (perimee) return
        // SOLENNITÉ (v1.0.27) : Shabbat / fête de l'Alliance en cours —
        // l'alarme ordinaire fait silence au profit du shofar (le
        // réarmement quotidien vient d'être fait ci-dessus). Marque de
        // sonnerie posée : le filet de sécurité (+45 s) reste muet aussi.
        val silencieuse = AlarmeScheduler.estSilencieuse(this, id, maintenant)
        AlarmeScheduler.marquerSonnerie(this, id)
        if (silencieuse) return

        // SONNERIE — service de premier plan démarré depuis une activity
        // VIVANTE : toujours autorisé, même Android 12+/14+ (les
        // restrictions FGS ne visent que les démarrages d'arrière-plan).
        val sonnerie = Intent(this, AlarmeSonnerieService::class.java)
            .putExtra(AlarmeScheduler.EXTRA_ID, id)
            .putExtra(AlarmeScheduler.EXTRA_TITRE, titre)
            .putExtra(AlarmeScheduler.EXTRA_CORPS, corps)
            .putExtra(AlarmeScheduler.EXTRA_SON, son)
        try {
            startForegroundService(sonnerie)
        } catch (_: Exception) {
            // Service refusé (cas extrême) : le filet de sécurité (+45 s)
            // exécutera son propre chemin (service ou notification plein
            // écran sonore) — l'écran est déjà affiché au-dessus du
            // verrouillage, la poussée Flutter ouvre l'écran de sonnerie.
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        canalSonnerieDart =
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger,
                canalSonnerie)
                .apply {
                    setMethodCallHandler { appel, resultat ->
                        when (appel.method) {
                            "alarmeLancee" -> resultat.success(alarmeCourante())
                            "arreterSonnerie" -> {
                                try {
                                    startService(
                                        Intent(
                                            this@MainActivity,
                                            AlarmeSonnerieService::class.java,
                                        ).setAction(
                                            AlarmeSonnerieService.ACTION_ARRETER,
                                        ),
                                    )
                                    // Sonnerie terminée : l'écran peut se
                                    // remettre en veille normalement.
                                    window.clearFlags(
                                        WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON,
                                    )
                                    resultat.success(true)
                                } catch (_: Exception) {
                                    // Service déjà arrêté : l'écran se ferme
                                    // simplement, rien à couper.
                                    resultat.success(false)
                                }
                            }
                            else -> resultat.notImplemented()
                        }
                    }
                }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, canalAlarmes)
            .setMethodCallHandler { appel, resultat ->
                when (appel.method) {
                    "planifierAlarme" -> {
                        try {
                            val arguments =
                                appel.arguments() as? Map<*, *> ?: emptyMap<Any, Any>()
                            val id = (arguments["id"] as Number).toInt()
                            val titre = arguments["titre"] as? String ?: "Alarme"
                            val corps = arguments["corps"] as? String ?: ""
                            val son = arguments["son"] as? String ?: "shofar"
                            val mode = arguments["mode"] as? String
                                ?: AlarmeScheduler.MODE_ALARME
                            val repetitionHeure =
                                (arguments["repetitionHeure"] as? Number)?.toInt()
                            val repetitionMinute =
                                (arguments["repetitionMinute"] as? Number)?.toInt()
                            // Quotidienne : l'instant natif est calculé ici
                            // (prochaine occurrence) — l'instant Dart est
                            // fourni pour les alarmes ponctuelles.
                            val epochMs: Long = if (repetitionHeure != null &&
                                repetitionMinute != null && repetitionHeure >= 0
                            ) {
                                AlarmeScheduler.prochaineOccurrence(
                                    repetitionHeure,
                                    repetitionMinute,
                                    System.currentTimeMillis(),
                                )
                            } else {
                                (arguments["epochMs"] as Number).toLong()
                            }
                            AlarmeScheduler.planifier(
                                this, id, titre, corps, son, epochMs, mode,
                                repetitionHeure, repetitionMinute,
                            )
                            resultat.success(true)
                        } catch (_: Exception) {
                            resultat.success(false)
                        }
                    }
                    "annulerAlarme" -> {
                        try {
                            val arguments =
                                appel.arguments() as? Map<*, *> ?: emptyMap<Any, Any>()
                            val id = (arguments["id"] as Number).toInt()
                            AlarmeScheduler.annuler(this, id)
                            resultat.success(true)
                        } catch (_: Exception) {
                            resultat.success(false)
                        }
                    }
                    "annulerToutAlarmes" -> {
                        try {
                            AlarmeScheduler.annulerTout(this)
                            resultat.success(true)
                        } catch (_: Exception) {
                            resultat.success(false)
                        }
                    }
                    "statutAlarmes" -> {
                        // STATUT D'ARMEMENT RÉEL (v1.0.24, enrichi v1.0.25) :
                        // la liste des alarmes portées par le SYSTÈME
                        // (persistance native) PLUS l'état RÉEL du téléphone :
                        //   • prochainSystemeMs = prochaine alarme « horloge »
                        //     que AlarmManager porte TOUTES applications
                        //     confondues (nextAlarmClock) — si -1, le système
                        //     ne porte AUCUNE alarme : les surcouches ont
                        //     annulé les alarmes armées (force-stop) ;
                        //   • batterieExemptee = exemption d'optimisation de
                        //     batterie — la cause n°1 des alarmes tuées.
                        // L'utilisateur VOIT le diagnostic honnête sur la
                        // carte « Fiabilité des alarmes ».
                        try {
                            val liste = AlarmeScheduler.alarmesPersistees(this)
                            val gestionnaireAlarmes = getSystemService(
                                Context.ALARM_SERVICE) as AlarmManager
                            val prochainSysteme =
                                gestionnaireAlarmes.nextAlarmClock?.triggerTime
                                    ?: -1L
                            val gestionnaireEnergie = getSystemService(
                                Context.POWER_SERVICE) as PowerManager
                            val batterieExemptee =
                                gestionnaireEnergie.isIgnoringBatteryOptimizations(
                                    packageName,
                                )
                            resultat.success(mapOf(
                                "alarmes" to liste.map { entree ->
                                    mapOf(
                                        "id" to entree.optInt("id"),
                                        "titre" to entree.optString("titre", ""),
                                        "epochMs" to entree.optLong("epoch", 0L),
                                        "mode" to entree.optString(
                                            "mode", AlarmeScheduler.MODE_ALARME),
                                        "repHeure" to entree.optInt("rep_heure", -1),
                                        "repMinute" to entree.optInt("rep_minute", 0),
                                    )
                                },
                                "prochainSystemeMs" to prochainSysteme,
                                "batterieExemptee" to batterieExemptee,
                            ))
                        } catch (_: Exception) {
                            resultat.success(mapOf<String, Any?>(
                                "alarmes" to emptyList<Map<String, Any?>>(),
                                "prochainSystemeMs" to -1L,
                                "batterieExemptee" to true,
                            ))
                        }
                    }
                    "ouvrirReglagesOem" -> {
                        try {
                            resultat.success(ouvrirReglagesOem())
                        } catch (_: Exception) {
                            resultat.success(false)
                        }
                    }
                    "definirExclusions" -> {
                        // SOLENNITÉS (v1.0.27) : intervalles [entrée, sortie)
                        // des Shabbats/fêtes (ms) — les alarmes ordinaires
                        // qui tombent dedans font silence au profit du
                        // shofar (demande utilisateur).
                        try {
                            val arguments =
                                appel.arguments() as? Map<*, *>
                                    ?: emptyMap<Any, Any>()
                            val brut =
                                arguments["intervalles"] as? List<*>
                                    ?: emptyList<Any>()
                            val intervalles = brut.mapNotNull { element ->
                                val pair = element as? List<*>
                                    ?: return@mapNotNull null
                                val debut =
                                    (pair.getOrNull(0) as? Number)?.toLong()
                                val fin =
                                    (pair.getOrNull(1) as? Number)?.toLong()
                                if (debut != null && fin != null) {
                                    debut to fin
                                } else {
                                    null
                                }
                            }
                            AlarmeScheduler.definirExclusions(this, intervalles)
                            resultat.success(true)
                        } catch (_: Exception) {
                            resultat.success(false)
                        }
                    }
                    "sentinelleActualiser" -> {
                        // SENTINELLE (v1.0.27) : après chaque reprogrammation
                        // Dart — le gardien de premier plan suit l'armement.
                        AlarmeSentinelleService.actualiser(this)
                        resultat.success(true)
                    }
                    else -> resultat.notImplemented()
                }
            }
    }

    /** FIABILITÉ CONSTRUCTEUR (v1.0.24) — la cause n°1 des « alarmes qui ne
     *  sonnent que l'application ouverte » : les surcouches des fabricants
     *  (Xiaomi MIUI, Oppo/Realme/OnePlus ColorOS, Vivo FuntouchOS, Huawei/
     *  Honor EMUI-MagicOS, Samsung) FORCENT L'ARRÊT de l'application au
     *  balayage des récents et BLOQUENT alors broadcasts et AlarmManager —
     *  l'app Horloge du constructeur, elle, est en liste blanche. Le remède
     *  côté utilisateur : autoriser le DÉMARRAGE AUTOMATIQUE (+ batterie
     *  « sans restriction ») pour Horloge Céleste. Cette méthode ouvre la
     *  page exacte de la surcouche — premier intent qui répond, sinon la
     *  page système de l'application en repli universel. */
    private fun ouvrirReglagesOem(): Boolean {
        val fabricant = listOf(
            Build.MANUFACTURER, Build.BRAND, Build.DEVICE,
        ).joinToString(" ").lowercase()
        val cibles = mutableListOf<Pair<String, String>>()
        if (fabricant.contains("xiaomi") || fabricant.contains("redmi") ||
            fabricant.contains("poco")
        ) {
            cibles += "com.miui.securitycenter" to
                "com.miui.permcenter.autostart.AutoStartManagementActivity"
        }
        if (fabricant.contains("oppo") || fabricant.contains("realme") ||
            fabricant.contains("oneplus")
        ) {
            cibles += "com.coloros.safecenter" to
                "com.coloros.safecenter.permission.startup.StartupAppListActivity"
            cibles += "com.heytap.safecenter" to
                "com.heytap.safecenter.permission.startup.StartupAppListActivity"
            cibles += "com.oppo.safe" to
                "com.oppo.safe.permission.startup.StartupAppListActivity"
        }
        if (fabricant.contains("vivo")) {
            cibles += "com.vivo.permissionmanager" to
                "com.vivo.permissionmanager.activity.BgStartUpManagerActivity"
        }
        if (fabricant.contains("huawei") || fabricant.contains("honor")) {
            cibles += "com.huawei.systemmanager" to
                "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity"
            cibles += "com.huawei.systemmanager" to
                "com.huawei.systemmanager.appcontrol.activity.StartupAppControlActivity"
        }
        if (fabricant.contains("samsung")) {
            cibles += "com.samsung.android.sm" to
                "com.samsung.android.sm.ui.battery.BatteryActivity"
            cibles += "com.samsung.android.lox" to
                "com.samsung.android.lox.autorun.UnmonitoredAppsActivity"
        }
        for ((paquet, classe) in cibles) {
            try {
                startActivity(
                    Intent()
                        .setClassName(paquet, classe)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                )
                return true
            } catch (_: Exception) {
                // Surcouche absente / nom changé : essaie la cible suivante.
            }
        }
        // Repli universel : page système de l'application (batterie,
        // notifications… l'utilisateur y trouve « Batterie » puis
        // « Sans restriction »).
        return try {
            startActivity(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS.let {
                    Intent(it, Uri.parse("package:$packageName"))
                }.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
            true
        } catch (_: Exception) {
            false
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        // DÉCLENCHEUR PRINCIPAL v1.0.26 : app DÉJÀ OUVERTE (donc écran
        // allumé) — l'alarme setAlarmClock relance l'activity (launchMode
        // singleTop) : traitement complet depuis l'activity (dédup,
        // réarmement, service de sonnerie), drapeaux verrouillage/écran
        // (re)posés, puis poussée immédiate à Flutter qui affiche l'écran
        // de sonnerie dessiné pour CE type.
        preparerEcranAlarme(intent)
        traiterDeclenchementAlarme(intent)
        val alarme = alarmeCourante()
        if (alarme != null) {
            canalSonnerieDart?.invokeMethod("alarmeDeclenchee", alarme)
        }
    }

    /// Alarme portée par l'intent de lancement courant, si elle vient de
    /// se déclencher en mode « alarme » (sonnerie plein écran). Retourne
    /// null pour un démarrage normal de l'application par son icône.
    private fun alarmeCourante(): Map<String, Any?>? {
        val intention = intent ?: return null
        val mode = intention.getStringExtra(AlarmeScheduler.EXTRA_MODE)
            ?: return null
        if (mode != AlarmeScheduler.MODE_ALARME) return null
        val id = intention.getIntExtra(AlarmeScheduler.EXTRA_ID, -1)
        if (id < 0) return null
        return mapOf(
            "id" to id,
            "titre" to intention.getStringExtra(AlarmeScheduler.EXTRA_TITRE),
            "corps" to intention.getStringExtra(AlarmeScheduler.EXTRA_CORPS),
            "son" to intention.getStringExtra(AlarmeScheduler.EXTRA_SON),
            "horodatage" to intention.getLongExtra(
                AlarmeSonnerieService.EXTRA_HORODATAGE,
                // Déclencheur principal v1.0.26 : l'horodatage de l'activity
                // est l'INSTANT CIBLE de l'alarme — la fraîcheur (≤ 2 min)
                // de l'écran de sonnerie se base dessus.
                intention.getLongExtra(
                    AlarmeScheduler.EXTRA_HORODATAGE_CIBLE, 0L,
                ),
            ),
        )
    }
}
