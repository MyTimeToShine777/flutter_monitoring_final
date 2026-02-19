package com.safeguard.child

import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager

/**
 * Listens for outgoing call intents. When the user dials the secret code
 * *#7378# (mnemonic: *#SEPT#), this receiver:
 *   1. Cancels the call so it doesn't go through
 *   2. Re-enables the launcher alias so the app is visible again
 *   3. Launches the main activity
 *
 * Register in AndroidManifest with android.intent.action.NEW_OUTGOING_CALL.
 */
class StealthDialerReceiver : BroadcastReceiver() {

    companion object {
        // The secret dialer code — *#7378#
        // Users type this on the phone dialer to reveal the hidden app.
        private const val SECRET_CODE = "*#7378#"
    }

    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action != Intent.ACTION_NEW_OUTGOING_CALL) return

        val dialedNumber = resultData ?: intent.getStringExtra(Intent.EXTRA_PHONE_NUMBER) ?: return

        if (dialedNumber == SECRET_CODE) {
            // Prevent the call from going through
            resultData = null

            // Re-enable the launcher alias
            context.packageManager.setComponentEnabledSetting(
                ComponentName(context, "${context.packageName}.MainActivityAlias"),
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                PackageManager.DONT_KILL_APP
            )

            // Launch the app
            val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            if (launchIntent != null) {
                launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                context.startActivity(launchIntent)
            } else {
                // Fallback: launch MainActivity directly
                val fallbackIntent = Intent(context, MainActivity::class.java)
                fallbackIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                context.startActivity(fallbackIntent)
            }
        }
    }
}
