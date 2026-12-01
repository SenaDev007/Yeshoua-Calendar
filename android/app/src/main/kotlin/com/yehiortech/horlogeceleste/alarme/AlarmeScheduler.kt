/// ⭐ PLANIFICATEUR D'ALARMES NATIF — remplace la planification du plugin
/// flutter_local_notifications par l'API des VRAIES horloges-réveils :
///   • mode « alarme »  → AlarmManager.setAlarmClock() : l'alarme sonne
///     EN TOUT CAS (Doze, veille, permissions d'alarmes exactes refusées,
///     OEM agressifs) car c'est l'API officielle des réveils — elle n'est
///     PAS soumise à SCHEDULE_EXACT_ALARM ;
///   • mode « rappel »  → setExactAndAllowWhileIdle() : notification
///     sonore simple (rappels J-7 / J-3 / J-24 h) sans écran de sonnerie.
///
/// Les alarmes pendantes sont PERSISTÉES en JSON (SharedPreferences) :
/// AlarmeBootReceiver les réarme après un redémarrage du téléphone ou
/// une mise à jour de l'application — sans passer par Flutter.
package com.yehiortech.horlogeceleste.alarme

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

object AlarmeScheduler {

    private const val PREFS = "hc_alarmes_natives"
    private const val CLE_LISTE = "alarmes"

    // Modes de déclenchement (extras + persistance).
    const val EXTRA_MODE = "mode"
    const val EXTRA_ID = "id"
    const val EXTRA_TITRE = "titre"
    const val EXTRA_CORPS = "corps"
    const val EXTRA_SON = "son"
    const val EXTRA_REPETITION_HEURE = "rep_heure"
    const val EXTRA_REPETITION_MINUTE = "rep_minute"
    const val MODE_ALARME = "alarme" // setAlarmClock + service de sonnerie plein écran
    const val MODE_RAPPEL = "rappel" // notification sonore simple

    /** Planifie (ou replanifie) une alarme. Si [repetitionHeure] est
     *  fournie, l'alarme est QUOTIDIENNE : l'écran de sonnerie la réarme
     *  lui-même pour le lendemain — indépendant de toute ouverture d'app. */
    fun planifier(
        context: Context,
        id: Int,
        titre: String,
        corps: String,
        son: String,
        epochMs: Long,
        mode: String,
        repetitionHeure: Int? = null,
        repetitionMinute: Int? = null,
    ) {
        val gestionnaire =
            context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intention = Intent(context, AlarmeReceiver::class.java)
            .putExtra(EXTRA_MODE, mode)
            .putExtra(EXTRA_ID, id)
            .putExtra(EXTRA_TITRE, titre)
            .putExtra(EXTRA_CORPS, corps)
            .putExtra(EXTRA_SON, son)
            .putExtra(EXTRA_REPETITION_HEURE, repetitionHeure ?: -1)
            .putExtra(EXTRA_REPETITION_MINUTE, repetitionMinute ?: -1)
        val operation = PendingIntent.getBroadcast(
            context,
            id,
            intention,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        try {
            when (mode) {
                MODE_ALARME -> {
                    // API des réveils : l'écran de sonnerie s'ouvre même en
                    // veille — jamais soumise à la permission d'alarmes
                    // exactes (SCHEDULE_EXACT_ALARM).
                    val affichage = PendingIntent.getActivity(
                        context,
                        id,
                        Intent(context, Class.forName("com.yehiortech.horlogeceleste.MainActivity")),
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                    )
                    gestionnaire.setAlarmClock(
                        AlarmManager.AlarmClockInfo(epochMs, affichage),
                        operation,
                    )
                }
                else -> {
                    // Rappels : alarme exacte simple (inexacte si refusée).
                    if (Build.VERSION.SDK_INT < 31 ||
                        gestionnaire.canScheduleExactAlarms()
                    ) {
                        gestionnaire.setExactAndAllowWhileIdle(
                            AlarmManager.RTC_WAKEUP, epochMs, operation)
                    } else {
                        gestionnaire.setAndAllowWhileIdle(
                            AlarmManager.RTC_WAKEUP, epochMs, operation)
                    }
                }
            }
        } catch (_: SecurityException) {
            // Un OEM verrouillé refuse l'alarme exacte : repli inexact —
            // l'alarme sonne avec un léger décalage plutôt que jamais.
            try {
                gestionnaire.setWindow(
                    AlarmManager.RTC_WAKEUP, epochMs, 60_000L, operation)
            } catch (_: Exception) {
                gestionnaire.set(AlarmManager.RTC_WAKEUP, epochMs, operation)
            }
        }
        persister(
            context, id, titre, corps, son, epochMs, mode,
            repetitionHeure, repetitionMinute,
        )
    }

    /** Annule une alarme planifiée (pending + persistance). */
    fun annuler(context: Context, id: Int) {
        val gestionnaire =
            context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intention = Intent(context, AlarmeReceiver::class.java)
        val operation = PendingIntent.getBroadcast(
            context, id, intention,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        )
        if (operation != null) gestionnaire.cancel(operation)
        ecrireListe(
            context,
            lireListe(context).filterNot { it.optInt("id") == id },
        )
    }

    /** Annule TOUTES les alarmes natives (reprogrammation complète Dart). */
    fun annulerTout(context: Context) {
        val gestionnaire =
            context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (entree in lireListe(context)) {
            val operation = PendingIntent.getBroadcast(
                context,
                entree.optInt("id"),
                Intent(context, AlarmeReceiver::class.java),
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
            )
            if (operation != null) gestionnaire.cancel(operation)
        }
        ecrireListe(context, emptyList())
    }

    /** REPRISE (redémarrage du téléphone / mise à jour de l'app) :
     *  réarme chaque alarme persistée — quotidiennes au prochain jour,
     *  ponctuelles si leur instant est à venir. Sans Flutter. */
    fun rearmAll(context: Context) {
        val maintenant = System.currentTimeMillis()
        for (entree in lireListe(context)) {
            val id = entree.optInt("id")
            if (id == 0) continue
            val repetitionHeure = entree.optInt("rep_heure", -1)
            val cible: Long = if (repetitionHeure >= 0) {
                prochaineOccurrence(
                    repetitionHeure, entree.optInt("rep_minute", 0), maintenant)
            } else {
                entree.optLong("epoch", 0L)
            }
            if (cible <= maintenant) continue
            planifier(
                context,
                id,
                entree.optString("titre", "Alarme"),
                entree.optString("corps", ""),
                entree.optString("son", "shofar"),
                cible,
                entree.optString("mode", MODE_ALARME),
                if (repetitionHeure >= 0) repetitionHeure else null,
                if (repetitionHeure >= 0) entree.optInt("rep_minute", 0) else null,
            )
        }
    }

    /** Re-arme une alarme QUOTIDIENNE pour le lendemain (après sonnerie) —
     *  appelé par le service / le récepteur, hors Flutter. */
    fun prochaineOccurrence(heure: Int, minute: Int, maintenant: Long): Long {
        val c = Calendar.getInstance().apply {
            timeInMillis = maintenant
            set(Calendar.HOUR_OF_DAY, heure)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        if (c.timeInMillis <= maintenant) c.add(Calendar.DAY_OF_YEAR, 1)
        return c.timeInMillis
    }

    /** Liste PUBLIQUE des alarmes persistées — statut d'armement réel
     *  affiché côté Dart (carte « Fiabilité des alarmes », v1.0.24) :
     *  l'utilisateur VOIT combien d'alarmes le système porte et quand la
     *  prochaine sonnera, même application fermée. */
    fun alarmesPersistees(context: Context): List<JSONObject> = lireListe(context)

    // ── Persistance JSON (SharedPreferences) ────────────────────────────

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun lireListe(context: Context): List<JSONObject> {
        val brut = prefs(context).getString(CLE_LISTE, null) ?: return emptyList()
        return try {
            val tableau = JSONArray(brut)
            (0 until tableau.length()).map { tableau.getJSONObject(it) }
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun ecrireListe(context: Context, entrees: List<JSONObject>) {
        val tableau = JSONArray()
        for (e in entrees) tableau.put(e)
        prefs(context).edit().putString(CLE_LISTE, tableau.toString()).apply()
    }

    private fun persister(
        context: Context,
        id: Int,
        titre: String,
        corps: String,
        son: String,
        epochMs: Long,
        mode: String,
        repetitionHeure: Int?,
        repetitionMinute: Int?,
    ) {
        val entrees = lireListe(context).filterNot { it.optInt("id") == id } +
            JSONObject().apply {
                put("id", id)
                put("titre", titre)
                put("corps", corps)
                put("son", son)
                put("epoch", epochMs)
                put("mode", mode)
                put("rep_heure", repetitionHeure ?: -1)
                put("rep_minute", repetitionMinute ?: -1)
            }
        ecrireListe(context, entrees)
    }
}
