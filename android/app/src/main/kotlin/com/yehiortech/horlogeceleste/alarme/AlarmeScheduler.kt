/// ⭐ PLANIFICATEUR D'ALARMES NATIF — remplace la planification du plugin
/// flutter_local_notifications par l'API des VRAIES horloges-réveils :
///   • mode « alarme »  → AlarmManager.setAlarmClock() avec le
///     DÉCLENCHEUR PRINCIPAL = une ACTIVITY (schéma de l'horloge Google
///     v1.0.26) : le système ouvre DIRECTEMENT MainActivity — écran
///     allumé au-dessus du verrouillage (showWhenLocked/turnScreenOn du
///     manifeste) — SANS passer par un broadcast, que les surcouches des
///     constructeurs (Xiaomi MIUI, Infinix/Tecno, Oppo, Honor…) bloquent
///     pour toute application « non autorisée ». L'activity démarre
///     ensuite le service de sonnerie depuis le PREMIER PLAN (toujours
///     autorisé) : son flux ALARM en boucle + vibration.
///     FILET DE SÉCURITÉ : setExactAndAllowWhileIdle 45 s plus tard sur
///     un BROADCAST (AlarmeReceiver) — si l'activity n'a pas pu se lancer
///     (surcouche extrême), le broadcast sonne quand même via le service
///     ou la notification plein écran sonore.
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
import com.yehiortech.horlogeceleste.MainActivity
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
    const val EXTRA_HORODATAGE_CIBLE = "horodatage_cible"
    const val MODE_ALARME = "alarme" // setAlarmClock → ACTIVITY + service de sonnerie plein écran
    const val MODE_RAPPEL = "rappel" // notification sonore simple

    // ACTION du déclencheur principal (activity) : distincte de toute
    // intention de lancement normale — le filtre d'égalité des
    // PendingIntent (action/composant) la sépare du PendingIntent
    // « affichage » de l'icône réveil de la barre de statut.
    const val ACTION_DECLENCHER = "com.yehiortech.horlogeceleste.DECLENCHER_ALARME"

    // DÉDUP (v1.0.26) : chaque alarme du mode « alarme » est armée DEUX
    // FOIS — setAlarmClock (ACTIVITY) PUIS setExactAndAllowWhileIdle 45 s
    // plus tard sur un BROADCAST (code 500000+id). Si les deux arrivent,
    // le second chemin déduit le doublon via la marque de sonnerie.
    // Fenêtre 5 minutes (horloge du premier arrivé ; l'occurrence suivante
    // d'une quotidienne est à J+1, sans risque de collision).
    const val FENETRE_DEDUP_MS = 300_000L
    private const val BASE_SECOURS = 500000
    private const val SECOURS_DELAI_MS = 45_000L

    // Code du PendingIntent « affichage » de l'icône réveil (barre de
    // statut) — DISTINCT du déclencheur (id) et du filet (500000+id) : deux
    // PendingIntent.getActivity de MÊME requestCode + même filtre
    // d'égalité s'écrasent mutuellement (extras non comparés), ce qui
    // annulait le déclencheur réel (défaut découvert v1.0.26).
    private const val BASE_AFFICHAGE = 700000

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
                    // API des réveils : JAMAIS soumise à la permission
                    // d'alarmes exactes (SCHEDULE_EXACT_ALARM).
                    // DÉCLENCHEUR PRINCIPAL (v1.0.26) = l'ACTIVITY elle-même
                    // (schéma de l'horloge Google) : le système ouvre
                    // MainActivity DIRECTEMENT au moment de l'alarme — écran
                    // allumé au-dessus du verrouillage (showWhenLocked/
                    // turnScreenOn dans le manifeste) — même application
                    // jamais rouverte, même téléphone verrouillé. Les
                    // surcouches ne bloquent pas ce chemin privilégié, alors
                    // qu'elles étouffent les broadcasts d'arrière-plan.
                    val declencheur = Intent(context, MainActivity::class.java)
                        .setAction(ACTION_DECLENCHER)
                        .addFlags(
                            Intent.FLAG_ACTIVITY_NEW_TASK or
                                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                                Intent.FLAG_ACTIVITY_CLEAR_TOP,
                        )
                        .putExtra(EXTRA_MODE, mode)
                        .putExtra(EXTRA_ID, id)
                        .putExtra(EXTRA_TITRE, titre)
                        .putExtra(EXTRA_CORPS, corps)
                        .putExtra(EXTRA_SON, son)
                        .putExtra(EXTRA_REPETITION_HEURE, repetitionHeure ?: -1)
                        .putExtra(EXTRA_REPETITION_MINUTE, repetitionMinute ?: -1)
                        .putExtra(EXTRA_HORODATAGE_CIBLE, epochMs)
                    val ouverture = PendingIntent.getActivity(
                        context,
                        id,
                        declencheur,
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                    )
                    // Icône « réveil » de la barre de statut : tap → ouvre
                    // l'application normalement (SANS extras — jamais d'écran
                    // de sonnerie fantôme). Code 700000+id et sans ACTION :
                    // empreinte DISTINCTE du déclencheur ci-dessus.
                    val affichage = PendingIntent.getActivity(
                        context,
                        BASE_AFFICHAGE + id,
                        Intent(context, MainActivity::class.java),
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                    )
                    gestionnaire.setAlarmClock(
                        AlarmManager.AlarmClockInfo(epochMs, affichage),
                        ouverture,
                    )
                    // FILET DE SÉCURITÉ (v1.0.25) : broadcast exact 45 s
                    // après la principale — si l'activity n'a pas pu se
                    // lancer (surcouche extrême), le récepteur sonne via le
                    // service ou la notification plein écran sonore. Doublon
                    // déduit par la marque de sonnerie si les deux arrivent.
                    try {
                        gestionnaire.setExactAndAllowWhileIdle(
                            AlarmManager.RTC_WAKEUP,
                            epochMs + SECOURS_DELAI_MS,
                            secours(context, id, intention),
                        )
                    } catch (_: Exception) {
                        // Alarmes exactes refusées : repli fenêtre 2 min.
                        try {
                            gestionnaire.setWindow(
                                AlarmManager.RTC_WAKEUP,
                                epochMs + SECOURS_DELAI_MS, 120_000L,
                                secours(context, id, intention),
                            )
                        } catch (_: Exception) {
                            // Système verrouillé : la principale suffit.
                        }
                    }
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

    /** PendingIntent du FILET DE SÉCURITÉ — même intention, second code
     *  (BASE_SECOURS + id) : deux déclenchements distincts du récepteur. */
    private fun secours(context: Context, id: Int, intention: Intent): PendingIntent =
        PendingIntent.getBroadcast(
            context, BASE_SECOURS + id, intention,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    /** HORODATAGE du dernier déclenchement réel d'une alarme — le
     *  récepteur déduit les DOUBLONS (principale + filet de sécurité
     *  arrivant tous les deux) sans jamais couper une alarme distincte. */
    fun derniereSonnerie(context: Context, id: Int): Long =
        prefs(context).getLong("derniere_sonnerie_$id", 0L)

    fun marquerSonnerie(context: Context, id: Int) {
        prefs(context).edit()
            .putLong("derniere_sonnerie_$id", System.currentTimeMillis())
            .apply()
    }

    /** Annule une alarme planifiée (pendings activity + broadcast + filet
     *  + icône réveil + persistance). */
    fun annuler(context: Context, id: Int) {
        val gestionnaire =
            context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        annulerOperation(context, gestionnaire, id)
        annulerOperation(context, gestionnaire, BASE_SECOURS + id)
        annulerActivite(context, gestionnaire, id, avecAction = true)
        annulerActivite(context, gestionnaire, BASE_AFFICHAGE + id, avecAction = false)
        ecrireListe(
            context,
            lireListe(context).filterNot { it.optInt("id") == id },
        )
    }

    private fun annulerOperation(
        context: Context,
        gestionnaire: AlarmManager,
        code: Int,
    ) {
        val operation = PendingIntent.getBroadcast(
            context, code, Intent(context, AlarmeReceiver::class.java),
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        )
        if (operation != null) gestionnaire.cancel(operation)
    }

    /** Annule un PendingIntent ACTIVITY — soit le déclencheur (action
     *  DECLENCHER, v1.0.26), soit l'icône réveil (sans action) : la
     *  recherche FLAG_NO_CREATE exige le MÊME filtre d'égalité (action +
     *  composant) que la création, sinon le pending n'est pas trouvé.
     *  L'annulation par broadcast seule laissait une activity pendante qui
     *  se lançait encore à l'heure oubliée (défaut v1.0.25). */
    private fun annulerActivite(
        context: Context,
        gestionnaire: AlarmManager,
        code: Int,
        avecAction: Boolean,
    ) {
        val intention = Intent(context, MainActivity::class.java)
        if (avecAction) intention.setAction(ACTION_DECLENCHER)
        val operation = PendingIntent.getActivity(
            context, code, intention,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        )
        if (operation != null) gestionnaire.cancel(operation)
    }

    /** Annule TOUTES les alarmes natives (reprogrammation complète Dart). */
    fun annulerTout(context: Context) {
        val gestionnaire =
            context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (entree in lireListe(context)) {
            val id = entree.optInt("id")
            annulerOperation(context, gestionnaire, id)
            annulerOperation(context, gestionnaire, BASE_SECOURS + id)
            annulerActivite(context, gestionnaire, id, avecAction = true)
            annulerActivite(context, gestionnaire, BASE_AFFICHAGE + id, avecAction = false)
        }
        ecrireListe(context, emptyList())
    }

    /** APRÈS DÉCLENCHEMENT d'une alarme du mode « alarme » — partagé par
     *  l'activity (déclencheur principal, v1.0.26) et le récepteur (filet)
     *  : quotidienne réarmée au lendemain, ponctuelle retirée. JAMAIS
     *  faillible : un échec ici ne doit jamais empêcher la sonnerie. */
    fun apresDeclenchement(
        context: Context,
        id: Int,
        titre: String,
        corps: String,
        son: String,
        mode: String,
        repetitionHeure: Int,
        repetitionMinute: Int,
    ) {
        try {
            if (repetitionHeure >= 0) {
                planifier(
                    context, id, titre, corps, son,
                    prochaineOccurrence(
                        repetitionHeure, repetitionMinute,
                        System.currentTimeMillis()),
                    mode, repetitionHeure, repetitionMinute,
                )
            } else {
                // Ponctuelle : sonnée — retirée de la persistance.
                annuler(context, id)
            }
        } catch (_: Exception) {
            // Sonnerie d'abord — le réarmement sera refait par la
            // replanification suivante (ouverture, boot, changement de jour).
        }
        // SENTINELLE (v1.0.27) : le processus vient de vivre un
        // déclenchement — notification actualisée (prochaine alarme) et
        // service relancé au premier plan : le processus reste hors de
        // l'état « arrêtée », ses PendingIntent restent valides.
        AlarmeSentinelleService.actualiser(context)
    }

    /** REPRISE (redémarrage du téléphone / mise à jour de l'app) :
     *  réarme chaque alarme persistée — quotidiennes au prochain jour,
     *  ponctuelles si leur instant est à venir. Sans Flutter. */
    fun rearmAll(context: Context) {
        val maintenant = System.currentTimeMillis()
        for (entree in lireListe(context)) {
            // UNE entrée corrompue (JSON, ID 0, OEM verrouillé) ne doit
            // JAMAIS annuler le réarmement des AUTRES (v1.0.25) — au boot,
            // chaque alarme doit repartir indépendamment.
            try {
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
            } catch (_: Exception) {
                // Entrée suivante.
            }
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

    /** Liste PUBLIQUE des alarmes persistées — état d'armement réel
     *  renvoyé au canal « statutAlarmes » (diagnostic côté Dart). */
    fun alarmesPersistees(context: Context): List<JSONObject> = lireListe(context)

    // ── SOLENNITÉS (v1.0.27) — demande utilisateur : « Shabbat et les
    //    autres fêtes de l'Alliance doivent PRIMER sur l'alarme ordinaire :
    //    l'ordinaire fait silence et c'est la sonnerie de la fête qui
    //    retentit ». Intervalles [entrée, sortie) en millisecondes,
    //    poussés par Dart à chaque reprogrammation depuis les événements
    //    du calendrier biblique (EvenementShofar.entree / .sortie — du
    //    coucher d'ENTRÉE au coucher de SORTIE). Au déclenchement d'une
    //    alarme ORDINAIRE (identifiants < 100 : RHEMA du matin /
    //    après-midi / méditation / soir + horizons 30-56), si l'instant
    //    tombe dans un intervalle : ELLE FAIT SILENCE — le shofar de la
    //    solennité sonne à sa place. Shofars (100+), rappels (400+/600+)
    //    et alarmes personnalisées (1000+) ne sont JAMAIS silenciés.
    private const val CLE_EXCLUSIONS = "exclusions"

    /** Définit la liste des intervalles de solennités (remplace). */
    fun definirExclusions(context: Context, intervalles: List<Pair<Long, Long>>) {
        val tableau = JSONArray()
        for ((debut, fin) in intervalles) {
            tableau.put(JSONArray().put(debut).put(fin))
        }
        prefs(context).edit()
            .putString(CLE_EXCLUSIONS, tableau.toString()).apply()
    }

    /** VRAI si cette alarme ORDINAIRE tombe DANS une solennité en cours
     *  (Shabbat / fête de l'Alliance) : elle fait silence au profit du
     *  shofar — le réarmement quotidien reste fait de son côté. */
    fun estSilencieuse(context: Context, id: Int, instantMs: Long): Boolean {
        if (id >= 100) return false
        val brut = prefs(context).getString(CLE_EXCLUSIONS, null) ?: return false
        return try {
            val tableau = JSONArray(brut)
            (0 until tableau.length()).any { i ->
                val intervalle = tableau.optJSONArray(i)
                    ?: return@any false
                instantMs >= intervalle.optLong(0) &&
                    instantMs < intervalle.optLong(1)
            }
        } catch (_: Exception) {
            false
        }
    }

    /** PROCHAINE alarme armée (persistance) — alimente la notification
     *  SENTINELLE : {titre, cible}. Quotidiennes → prochaine occurrence ;
     *  ponctuelles → leur instant s'il est à venir. Null si rien d'armé. */
    fun prochaineArmee(context: Context): JSONObject? {
        val maintenant = System.currentTimeMillis()
        var retenue: JSONObject? = null
        var cibleRetenue = Long.MAX_VALUE
        for (entree in lireListe(context)) {
            val repetitionHeure = entree.optInt("rep_heure", -1)
            val cible = if (repetitionHeure >= 0) {
                prochaineOccurrence(
                    repetitionHeure,
                    entree.optInt("rep_minute", 0),
                    maintenant,
                )
            } else {
                val epoch = entree.optLong("epoch", 0L)
                if (epoch <= maintenant) continue
                epoch
            }
            if (cible < cibleRetenue) {
                cibleRetenue = cible
                retenue = JSONObject()
                    .put("titre", entree.optString("titre", "Alarme"))
                    .put("cible", cible)
            }
        }
        return retenue
    }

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
