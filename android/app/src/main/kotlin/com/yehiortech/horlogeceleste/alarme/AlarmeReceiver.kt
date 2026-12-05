/// ⭐ RÉCEPTEUR D'ALARME — FILET DE SÉCURITÉ (v1.0.26) : depuis que le
/// déclencheur principal setAlarmClock ouvre DIRECTEMENT MainActivity
/// (schéma de l'horloge Google — les surcouches des constructeurs ne
/// bloquent pas ce chemin, alors qu'elles étouffent les broadcasts
/// d'arrière-plan), ce récepteur n'est armé QUE 45 s après la principale
/// (setExactAndAllowWhileIdle) : si l'activity n'a pas pu se lancer
/// (surcouche extrême), il sonne à son tour via le service de sonnerie ou
/// la notification plein écran sonore ; si la principale a déjà sonné, la
/// marque de sonnerie (fenêtre 5 min) déduit le doublon. Modes :
///   • mode « alarme »  → démarre le service de sonnerie AU PREMIER PLAN
///     (plein écran + boucle sonore sur le flux ALARM + vibration) ;
///   • mode « rappel »  → affiche directement la notification sonore du
///     canal dédié (J-7 / J-3 / J-24 h — pas d'écran de sonnerie).
/// Les alarmes QUOTIDIENNES sont réarmées ici pour le lendemain — sans
/// passer par Flutter, même application jamais rouverte.
package com.yehiortech.horlogeceleste.alarme

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.os.PowerManager

class AlarmeReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intention: Intent) {
        // goAsync + WAKELOCK PARTIEL (v1.0.25) : le récepteur ne dispose
        // que de ~10 s de CPU avant que l'appareil ne se rendorme (Doze)
        // — le démarrage du service de sonnerie doit être GARANTI : veille
        // partielle tenue 20 s, résultat du broadcast terminé à la main.
        val attente = goAsync()
        val application = context.applicationContext
        val veilleur = (application.getSystemService(Context.POWER_SERVICE)
            as PowerManager).newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK, "HorlogeCeleste:AlarmeReceiver",
        )
        try {
            veilleur.acquire(20_000L)
            traiter(application, intention)
        } finally {
            try {
                veilleur.release()
            } catch (_: Exception) {
                // Déjà relâché par le délai de sécurité.
            }
            attente.finish()
        }
    }

    private fun traiter(context: Context, intention: Intent) {
        val mode = intention.getStringExtra(AlarmeScheduler.EXTRA_MODE)
            ?: AlarmeScheduler.MODE_ALARME
        val id = intention.getIntExtra(AlarmeScheduler.EXTRA_ID, 0)
        val titre = intention.getStringExtra(AlarmeScheduler.EXTRA_TITRE)
            ?: "Alarme spirituelle"
        val corps = intention.getStringExtra(AlarmeScheduler.EXTRA_CORPS) ?: ""
        val son = intention.getStringExtra(AlarmeScheduler.EXTRA_SON) ?: "shofar"
        val repetitionHeure =
            intention.getIntExtra(AlarmeScheduler.EXTRA_REPETITION_HEURE, -1)
        val repetitionMinute =
            intention.getIntExtra(AlarmeScheduler.EXTRA_REPETITION_MINUTE, -1)

        // DÉDUP NATIF (v1.0.25) : l'alarme est armée DEUX FOIS
        // (setAlarmClock + filet de sécurité 45 s) — si les DEUX
        // déclenchements arrivent, le second est ignoré (fenêtre 90 s) :
        // le premier a déjà réarmé la quotidienne / retiré la ponctuelle.
        val maintenant = System.currentTimeMillis()
        if (maintenant - AlarmeScheduler.derniereSonnerie(context, id) <
            AlarmeScheduler.FENETRE_DEDUP_MS
        ) {
            return
        }
        AlarmeScheduler.marquerSonnerie(context, id)

        // Alarme QUOTIDIENNE : réarmement immédiat pour le lendemain —
        // indépendant de toute ouverture de l'application, logique partagée
        // avec l'activity (v1.0.26). JAMAIS FAILLIBLE : un échec ici (limite
        // d'alarmes OEM, JSON…) ne doit JAMAIS empêcher la sonnerie en cours
        // — l'ancienne version laissait l'exception remonter et TOUT le
        // déclenchement mourait (cause n°1 des alarmes muettes même
        // broadcast reçu).
        AlarmeScheduler.apresDeclenchement(
            context, id, titre, corps, son, mode,
            repetitionHeure, repetitionMinute,
        )

        // SOLENNITÉ (v1.0.27) : Shabbat / fête en cours — l'alarme
        // ordinaire fait silence au profit du shofar (réarmement déjà
        // fait par apresDeclenchement ; le déclencheur principal fait le
        // même contrôle de son côté).
        if (AlarmeScheduler.estSilencieuse(context, id, maintenant)) return

        when (mode) {
            AlarmeScheduler.MODE_ALARME -> {
                val sonnerie = Intent(context, AlarmeSonnerieService::class.java)
                    .putExtra(AlarmeScheduler.EXTRA_ID, id)
                    .putExtra(AlarmeScheduler.EXTRA_TITRE, titre)
                    .putExtra(AlarmeScheduler.EXTRA_CORPS, corps)
                    .putExtra(AlarmeScheduler.EXTRA_SON, son)
                try {
                    // Contexte APPLICATION : le contexte du récepteur peut
                    // être restreint sur certaines surcouches Android 14+.
                    context.startForegroundService(sonnerie)
                } catch (_: Exception) {
                    // Service refusé (contexte restreint, surcouche) :
                    // repli notification PLEIN ÉCRAN sonore (v1.0.25) —
                    // l'écran s'allume même verrouillé, jamais muet sans
                    // raison (l'ancien repli n'allumait pas l'écran).
                    notifierRappel(context, id, titre, corps, son,
                        pleinEcran = true)
                }
            }
            else -> notifierRappel(context, id, titre, corps, son)
        }
    }

    companion object {

        /** Notification sonore simple (rappels) sur le canal du son choisi —
         *  les canaux sont figés AVEC leur son brut (res/raw) et le flux
         *  ALARM (volume du réveil, jamais le volume des notifications).
         *  [pleinEcran] (v1.0.25) : repli de la SONNERIE quand le service
         *  ne peut pas démarrer — setFullScreenIntent allume l'écran et
         *  s'affiche par-dessus l'écran de verrouillage. */
        fun notifierRappel(
            context: Context,
            id: Int,
            titre: String,
            corps: String,
            son: String,
            pleinEcran: Boolean = false,
        ) {
            val gestionnaire = context.getSystemService(
                Context.NOTIFICATION_SERVICE) as NotificationManager
            creerCanalRappel(context, gestionnaire, son)
            val actionArreter = PendingIntent.getBroadcast(
                context,
                990000 + id,
                Intent(context, AlarmeArretReceiver::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            // Notification.Builder natif (pas de dépendance androidx) :
            // canal obligatoire dès Android 8, sinon builder simple.
            val constructeur = if (Build.VERSION.SDK_INT >= 26) {
                Notification.Builder(context, "alarmes_${son}_v2")
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(context)
            }
            if (pleinEcran) {
                // L'ouverture transporte l'IDENTITÉ de l'alarme (id, titre,
                // corps, son) : Flutter affiche l'écran de sonnerie dessiné
                // pour CE type, même lancement à froid.
                val lancement =
                    context.packageManager.getLaunchIntentForPackage(
                        context.packageName,
                    )?.apply {
                        putExtra(AlarmeScheduler.EXTRA_ID, id)
                        putExtra(AlarmeScheduler.EXTRA_TITRE, titre)
                        putExtra(AlarmeScheduler.EXTRA_CORPS, corps)
                        putExtra(AlarmeScheduler.EXTRA_SON, son)
                        putExtra(AlarmeScheduler.EXTRA_MODE,
                            AlarmeScheduler.MODE_ALARME)
                        addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or
                            Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                if (lancement != null) {
                    constructeur.setFullScreenIntent(
                        PendingIntent.getActivity(
                            context, 0, lancement,
                            PendingIntent.FLAG_UPDATE_CURRENT or
                                PendingIntent.FLAG_IMMUTABLE,
                        ),
                        true,
                    )
                }
            }
            val styleGros = Notification.BigTextStyle().bigText(corps)
            val notification = constructeur
                .setSmallIcon(context.applicationInfo.icon)
                .setContentTitle(titre)
                .setContentText(corps)
                .setStyle(styleGros)
                .setPriority(Notification.PRIORITY_MAX)
                .setCategory(Notification.CATEGORY_ALARM)
                .setAutoCancel(true)
                .setContentIntent(actionArreter)
                .build()
            try {
                gestionnaire.notify(id, notification)
            } catch (_: SecurityException) {
                // POST_NOTIFICATIONS refusé : rien d'affichable — l'app a
                // demandé la permission à l'ouverture, cas très rare.
            }
        }

        /** Crée nativement le canal d'un son s'il n'existe pas encore —
         *  mêmes identifiants que les canaux Dart (« alarmes_<son>_v2 ») :
         *  création idempotente, jamais de doublon. */
        fun creerCanalRappel(
            context: Context,
            gestionnaire: NotificationManager,
            son: String,
        ) {
            if (Build.VERSION.SDK_INT < 26) return
            val canal = NotificationChannel(
                "alarmes_${son}_v2",
                "Alarmes — ${son.replaceFirstChar { it.uppercase() }}",
                NotificationManager.IMPORTANCE_HIGH,
            )
            canal.description =
                "Rappels spirituels Horloge Céleste — son $son"
            canal.enableVibration(true)
            canal.vibrationPattern =
                longArrayOf(0, 400, 200, 400, 200, 600)
            if (son != "silence") {
                val attributs = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                canal.setSound(
                    Uri.parse("android.resource://" +
                        "${context.packageName}/raw/$son"),
                    attributs,
                )
            } else {
                canal.setSound(null, null)
            }
            gestionnaire.createNotificationChannel(canal)
        }
    }
}

/** Récepteur « OK » : retire la notification de rappel de l'écran. */
class AlarmeArretReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intention: Intent) {
        val gestionnaire = context.getSystemService(
            Context.NOTIFICATION_SERVICE) as NotificationManager
        gestionnaire.cancelAll()
    }
}
