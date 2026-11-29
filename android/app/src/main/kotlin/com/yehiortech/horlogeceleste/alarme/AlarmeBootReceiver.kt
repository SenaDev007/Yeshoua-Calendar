/// ⭐ REPRISE APRÈS REDÉMARRAGE — BOOT_COMPLETED / MY_PACKAGE_REPLACED /
/// QUICKBOOT_POWERON : réarme toutes les alarmes persistées
/// (AlarmeScheduler) sans passer par Flutter — le téléphone redémarre,
/// les RHEMA et les rappels restent armés.
package com.yehiortech.horlogeceleste.alarme

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class AlarmeBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intention: Intent) {
        when (intention.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            "android.intent.action.QUICKBOOT_POWERON",
            -> AlarmeScheduler.rearmAll(context)
        }
    }
}
