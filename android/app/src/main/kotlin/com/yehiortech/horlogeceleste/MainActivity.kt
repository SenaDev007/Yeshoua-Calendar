package com.yehiortech.horlogeceleste

import com.yehiortech.horlogeceleste.alarme.AlarmeScheduler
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

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
}
