/// ⭐ SERVICE DE SONNERIE AU PREMIER PLAN — le cœur de l'alarme qui
/// SONNE VRAIMENT, comme un réveil-matin natif :
///   • notification plein écran (USE_FULL_SCREEN_INTENT) — s'affiche par-
///     dessus l'écran de verrouillage ;
///   • son en BOUCLE sur le flux ALARM (MediaPlayer, USAGE_ALARM) — le
///     volume du réveil s'applique, jamais le volume des notifications ;
///   • vibration en boucle (VibrationEffect) — même téléphone silencieux ;
///   • arrêt auto après 5 minutes ; bouton « Arrêter » sur la notification ;
///   • foregroundServiceType=alarm : démarré depuis un récepteur
///     d'alarme setAlarmClock, exempté des restrictions d'arrière-plan.
package com.yehiortech.horlogeceleste.alarme

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator

class AlarmeSonnerieService : Service() {

    private var lecteur: MediaPlayer? = null
    private var vibreur: Vibrator? = null
    private var veilleur: PowerManager.WakeLock? = null
    private val handler = Handler(Looper.getMainLooper())

    private val arreter = Runnable { stoppeTout() }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(
        intention: Intent?,
        drapeaux: Int,
        identifiant: Int,
    ): Int {
        if (intention?.action == ACTION_ARRETER) {
            stoppeTout()
            return START_NOT_STICKY
        }
        val titre = intention?.getStringExtra(AlarmeScheduler.EXTRA_TITRE)
            ?: "Alarme spirituelle"
        val corps = intention?.getStringExtra(AlarmeScheduler.EXTRA_CORPS) ?: ""
        val son = intention?.getStringExtra(AlarmeScheduler.EXTRA_SON)
            ?: "shofar"
        val id = intention?.getIntExtra(AlarmeScheduler.EXTRA_ID, 0) ?: 0

        // ── Notification plein écran (s'affiche sur l'écran verrouillé) ──
        val gestionnaire = getSystemService(
            Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            val canal = NotificationChannel(
                CANAL_SONNERIE,
                "Sonnerie des alarmes",
                NotificationManager.IMPORTANCE_HIGH,
            )
            canal.description =
                "Écran de sonnerie plein écran des alarmes spirituelles"
            canal.setSound(null, null) // le son est joué par le service
            gestionnaire.createNotificationChannel(canal)
        }
        // L'ouverture transporte l'IDENTITÉ de l'alarme (id, titre, corps,
        // son, horodatage) : Flutter affiche l'écran de sonnerie dessiné
        // pour CE type — RHEMA du matin → lever du jour, après-midi →
        // zénith, méditation → Écritures, soir → nuit, autres → cadran
        // générique. L'horodatage distingue un déclenchement FRAIS d'un
        // reste d'intent ancien (app rouverte bien après la sonnerie).
        val lancement =
            packageManager.getLaunchIntentForPackage(packageName)?.apply {
                putExtra(AlarmeScheduler.EXTRA_ID, id)
                putExtra(AlarmeScheduler.EXTRA_TITRE, titre)
                putExtra(AlarmeScheduler.EXTRA_CORPS, corps)
                putExtra(AlarmeScheduler.EXTRA_SON, son)
                putExtra(AlarmeScheduler.EXTRA_MODE,
                    AlarmeScheduler.MODE_ALARME)
                putExtra(EXTRA_HORODATAGE, System.currentTimeMillis())
                addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_NEW_TASK)
            }
        val ouverture = PendingIntent.getActivity(
            this,
            0,
            lancement,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val stop = PendingIntent.getService(
            this,
            998_000,
            Intent(this, AlarmeSonnerieService::class.java)
                .setAction(ACTION_ARRETER),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val notification = Notification.Builder(this, CANAL_SONNERIE)
            .setSmallIcon(applicationInfo.icon)
            .setContentTitle(titre)
            .setContentText(corps)
            .setStyle(Notification.BigTextStyle().bigText(corps))
            .setCategory(Notification.CATEGORY_ALARM)
            .setPriority(Notification.PRIORITY_MAX)
            .setContentIntent(ouverture)
            .setFullScreenIntent(ouverture, true)
            .setOngoing(true)
            .setAutoCancel(false)
            .addAction(0, "Arrêter", stop)
            .build()
        if (Build.VERSION.SDK_INT >= 34) {
            // Type SPECIAL USE (aucun type « alarm » n'existe) — la
            // justification est déclarée dans le manifeste : horloge-réveil.
            startForeground(
                ID_NOTIFICATION,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
            )
        } else {
            startForeground(ID_NOTIFICATION, notification)
        }

        // ── Une sonnerie DÉJÀ EN COURS (deux alarmes quasi simultanées,
        //    principal + filet d'une autre alarme) est coupée — une seule
        //    boucle sonore à la fois, jamais deux lecteurs empilés. ──
        try {
            lecteur?.stop()
            lecteur?.release()
        } catch (_: Exception) {
            // Lecteur déjà libéré.
        }
        lecteur = null

        // ── Son en boucle sur le flux ALARM (volume du réveil) ──
        if (son != "silence") {
            try {
                val ressources = resources
                val idBrut = ressources.getIdentifier(son, "raw", packageName)
                if (idBrut != 0) {
                    // FLUX ALARM EXPLICITE (v1.0.25) : MediaPlayer.create
                    // sans attributs joue sur STREAM_MUSIC (volume média) —
                    // un volume média à zéro rendait l'alarme MUE. Les
                    // attributs USAGE_ALARM la rattachent au volume du
                    // RÉVEIL, comme un réveil-matin natif.
                    val lecteurNeuf = MediaPlayer()
                    lecteurNeuf.setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ALARM)
                            .setContentType(
                                AudioAttributes.CONTENT_TYPE_MUSIC)
                            .build(),
                    )
                    val descripteur = ressources.openRawResourceFd(idBrut)
                    lecteurNeuf.setDataSource(
                        descripteur.fileDescriptor,
                        descripteur.startOffset,
                        descripteur.length,
                    )
                    descripteur.close()
                    lecteurNeuf.isLooping = true
                    lecteurNeuf.prepare()
                    lecteurNeuf.start()
                    lecteur = lecteurNeuf
                }
            } catch (_: Exception) {
                // Ressource absente / lecteur refusé : la vibration reste.
            }
        }

        // ── Vibration en boucle — même téléphone en silencieux ──
        try {
            vibreur = if (Build.VERSION.SDK_INT >= 31) {
                (getSystemService(Vibrator::class.java))
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }
            vibreur?.vibrate(
                VibrationEffect.createWaveform(
                    longArrayOf(0, 700, 300, 700, 300, 1000),
                    0, // répétition du motif depuis le début
                ),
            )
        } catch (_: Exception) {
            // Appareil sans vibreur : le son suffit.
        }

        // ── Sécurité : arrêt automatique après 5 minutes ──
        handler.postDelayed(arreter, DUREE_MAX_MS)

        // ── CPU ÉVEILLÉ pendant toute la sonnerie (v1.0.25) : le son en
        // boucle et la vibration continuent même si le système rendort le
        // reste de l'appareil (Doze) — relâché à l'arrêt (stoppeTout).
        try {
            veilleur = (getSystemService(Context.POWER_SERVICE)
                as PowerManager).newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK, "HorlogeCeleste:Sonnerie",
            )
            veilleur?.acquire(DUREE_MAX_MS + 30_000L)
        } catch (_: Exception) {
            // Appareil sans wakelock disponible : le son continue quand même.
        }
        return START_NOT_STICKY
    }

    private fun stoppeTout() {
        handler.removeCallbacks(arreter)
        try {
            lecteur?.stop()
            lecteur?.release()
        } catch (_: Exception) {
            // Lecteur déjà libéré.
        }
        lecteur = null
        try {
            vibreur?.cancel()
        } catch (_: Exception) {
            // Pas de vibreur.
        }
        vibreur = null
        try {
            veilleur?.release()
        } catch (_: Exception) {
            // Déjà relâché par le délai de sécurité.
        }
        veilleur = null
        if (Build.VERSION.SDK_INT >= 29) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        stopSelf()
    }

    override fun onDestroy() {
        stoppeTout()
        super.onDestroy()
    }

    companion object {
        const val CANAL_SONNERIE = "sonnerie_plein_ecran"
        const val ACTION_ARRETER = "com.yehiortech.horlogeceleste.ARRETER_SONNERIE"
        const val EXTRA_HORODATAGE = "horodatage_ms"
        const val ID_NOTIFICATION = 4242
        const val DUREE_MAX_MS = 5 * 60_000L
    }
}
