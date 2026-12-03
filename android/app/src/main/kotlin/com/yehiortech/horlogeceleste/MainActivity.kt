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
        // App DÉJÀ OUVERTE (donc écran allumé) : la notification plein écran
        // relance l'activité (launchMode singleTop) — l'alarme fraîche est
        // poussée immédiatement à Flutter, qui affiche l'écran de sonnerie
        // dessiné. Les drapeaux verrouillage/écran sont (re)posés ici aussi
        // pour couvrir la sonnerie suivante.
        preparerEcranAlarme(intent)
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
                AlarmeSonnerieService.EXTRA_HORODATAGE, 0L,
            ),
        )
    }
}
