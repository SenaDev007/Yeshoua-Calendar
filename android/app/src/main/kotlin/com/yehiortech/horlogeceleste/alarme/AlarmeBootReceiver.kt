/// ⭐ REPRISE — BOOT_COMPLETED / MY_PACKAGE_REPLACED / QUICKBOOT_POWERON /
/// TIME_SET : réarme toutes les alarmes persistées (AlarmeScheduler) sans
/// passer par Flutter — le téléphone redémarre, l'app est mise à jour ou
/// l'HEURE est changée (voyage, sync réseau) : les RHEMA et les rappels
/// restent armés.
package com.yehiortech.horlogeceleste.alarme

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class AlarmeBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intention: Intent) {
        when (intention.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            "android.intent.action.QUICKBOOT_POWERON",
            -> {
                AlarmeScheduler.rearmAll(context)
                // SENTINELLE (v1.0.27) : dès le boot, le gardien de premier
                // plan redémarre — le processus reste vivant et hors de
                // l'état « arrêtée » tant que des alarmes sont armées.
                AlarmeSentinelleService.actualiser(context)
            }
        }
    }
}
