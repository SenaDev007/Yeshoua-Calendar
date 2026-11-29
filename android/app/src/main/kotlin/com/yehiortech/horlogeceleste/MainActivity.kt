package com.yehiortech.horlogeceleste

import android.content.Intent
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
                    else -> resultat.notImplemented()
                }
            }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        // App DÉJÀ OUVERTE : la notification plein écran relance l'activité
        // (launchMode singleTop) — l'alarme fraîche est poussée immédiatement
        // à Flutter, qui affiche l'écran de sonnerie dessiné.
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
