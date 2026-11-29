/// ⭐ RÉCEPTEUR D'ALARME — déclenché par AlarmManager (setAlarmClock pour
/// les alarmes, setExactAndAllowWhileIdle pour les rappels) :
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

class AlarmeReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intention: Intent) {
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

        // Alarme QUOTIDIENNE : réarmement immédiat pour le lendemain —
        // indépendant de toute ouverture de l'application (le jour où
        // l'utilisateur n'ouvre pas l'app, le RHEMA du matin sonne quand même).
        if (repetitionHeure >= 0) {
            AlarmeScheduler.planifier(
                context, id, titre, corps, son,
                AlarmeScheduler.prochaineOccurrence(
                    repetitionHeure, repetitionMinute, System.currentTimeMillis()),
                mode, repetitionHeure, repetitionMinute,
            )
        } else {
            // Ponctuelle : sonnée — retirée de la persistance.
            AlarmeScheduler.annuler(context, id)
        }

        when (mode) {
            AlarmeScheduler.MODE_ALARME -> {
                val sonnerie = Intent(context, AlarmeSonnerieService::class.java)
                    .putExtra(AlarmeScheduler.EXTRA_ID, id)
                    .putExtra(AlarmeScheduler.EXTRA_TITRE, titre)
                    .putExtra(AlarmeScheduler.EXTRA_CORPS, corps)
                    .putExtra(AlarmeScheduler.EXTRA_SON, son)
                try {
                    context.startForegroundService(sonnerie)
                } catch (_: Exception) {
                    // Appareil verrouillé contre les services : repli
                    // notification sonore (jamais muet sans raison).
                    notifierRappel(context, id, titre, corps, son)
                }
            }
            else -> notifierRappel(context, id, titre, corps, son)
        }
    }

    companion object {

        /** Notification sonore simple (rappels) sur le canal du son choisi —
         *  les canaux sont figés AVEC leur son brut (res/raw) et le flux
         *  ALARM (volume du réveil, jamais le volume des notifications). */
        fun notifierRappel(
            context: Context,
            id: Int,
            titre: String,
            corps: String,
            son: String,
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
