/// ⭐ SERVICE SENTINELLE (v1.0.27) — le bouclier contre le FORCE-STOP des
/// surcouches constructeurs (Xiaomi MIUI, Infinix/Tecno XOS-HiOS, Oppo,
/// Honor, Samsung…) : tant qu'une alarme est armée, ce service tourne au
/// PREMIER PLAN avec une notification discrète (« Alarmes armées —
/// prochaine : HH:MM »).
///
/// POURQUOI C'EST DÉCISIF : quand une surcouche force l'arrêt du
/// processus, l'application entre en « stopped state » — le système
/// ANNULE alors tous ses PendingIntent (le déclencheur ACTIVITY v1.0.26
/// comme le filet broadcast) et bloque tous ses récepteurs : RIEN ne
/// peut plus sonner, même setAlarmClock. Un service AU PREMIER PLAN fait
/// sortir l'application de l'état « arrêtée » — les surcouches ne
/// forcent PAS l'arrêt d'une app portant une notification de premier
/// plan (c'est le mécanisme des vraies apps réveil comme Sleep as
/// Android). Le service ne consomme ni CPU ni réseau : il ne fait QUE
/// vivre — AlarmManager fait tout le travail.
///
/// Démarré/actualisé : à chaque armement ou déclenchement
/// (AlarmeScheduler.apresDeclenchement), au boot (AlarmeBootReceiver),
/// et à chaque reprogrammation Dart (canal « sentinelleActualiser »).
/// Auto-arrêt quand plus aucune alarme armée.
package com.yehiortech.horlogeceleste.alarme

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Locale

class AlarmeSentinelleService : Service() {

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(
        intention: Intent?,
        drapeaux: Int,
        identifiant: Int,
    ): Int {
        // startForegroundService exige startForeground dans les 5 s —
        // appelé INCONDITIONNELLEMENT (crash sinon), puis auto-arrêt si
        // plus rien n'est armé (l'unique rôle de ce service est de tenir
        // le processus vivant tant que des alarmes existent).
        val prochaine = AlarmeScheduler.prochaineArmee(this)
        if (prochaine == null) {
            startForeground(ID_NOTIFICATION, notificationSansAlarme())
            retirerNotification()
            stopSelf()
            return START_NOT_STICKY
        }
        startForeground(ID_NOTIFICATION, notification(prochaine))
        // STICKY : si le système tue le processus (memory pressure), il le
        // relance — le processus reste hors « stopped state » en continu.
        return START_STICKY
    }

    /** Notification discrète de premier plan — prochaine alarme armée. */
    private fun notification(prochaine: JSONObject): Notification {
        val gestionnaire = getSystemService(
            Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            val canal = NotificationChannel(
                CANAL, "Alarmes armées",
                NotificationManager.IMPORTANCE_LOW,
            )
            canal.description =
                "Gardien des alarmes spirituelles — prochaine sonnerie"
            canal.setSound(null, null)
            canal.enableVibration(false)
            gestionnaire.createNotificationChannel(canal)
        }
        val heure = SimpleDateFormat("HH:mm", Locale.getDefault())
            .format(prochaine.optLong("cible", 0L))
        val constructeur = if (Build.VERSION.SDK_INT >= 26) {
            Notification.Builder(this, CANAL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return constructeur
            .setSmallIcon(applicationInfo.icon)
            .setContentTitle("Horloge Céleste — alarmes armées")
            .setContentText("Prochaine : ${prochaine.optString("titre")} à $heure")
            .setOngoing(true)
            .setCategory(Notification.CATEGORY_ALARM)
            .build()
    }

    /** Notification neutre (course rare : rien d'armé au démarrage) —
     *  retirée aussitôt par stopForeground(REMOVE). */
    private fun notificationSansAlarme(): Notification {
        val gestionnaire = getSystemService(
            Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            val canal = NotificationChannel(
                CANAL, "Alarmes armées",
                NotificationManager.IMPORTANCE_LOW,
            )
            canal.setSound(null, null)
            gestionnaire.createNotificationChannel(canal)
        }
        val constructeur = if (Build.VERSION.SDK_INT >= 26) {
            Notification.Builder(this, CANAL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return constructeur
            .setSmallIcon(applicationInfo.icon)
            .setContentTitle("Horloge Céleste")
            .setContentText("Alarmes spirituelles")
            .setOngoing(true)
            .build()
    }

    /** Retire la notification de premier plan (API 24 — garantie par le
     *  minSdk 24 de l'application). */
    private fun retirerNotification() {
        stopForeground(STOP_FOREGROUND_REMOVE)
    }

    companion object {
        private const val CANAL = "sentinelle_alarmes"
        private const val ID_NOTIFICATION = 990_001

        /** ACTUALISE la sentinelle : (re)démarre le service si au moins une
         *  alarme est armée, l'arrête sinon. JAMAIS faillible — un échec
         *  (FGS refusé par une surcouche) ne doit jamais casser l'appelant
         *  : dans ce cas l'application reste sur les défenses standard
         *  (déclencheur ACTIVITY + filet broadcast + réarmement natif). */
        fun actualiser(context: Context) {
            try {
                val application = context.applicationContext
                if (AlarmeScheduler.prochaineArmee(application) == null) {
                    application.stopService(
                        Intent(application, AlarmeSentinelleService::class.java),
                    )
                    return
                }
                application.startForegroundService(
                    Intent(application, AlarmeSentinelleService::class.java),
                )
            } catch (_: Exception) {
                // Service refusé (surcouche) : défenses standard inchangées.
            }
        }
    }
}
