package com.pradeepapp.log

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class UrlBlockerBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (BlockerManager.isEffectiveBlockingActive(context)) {
            BlockerManager.syncRuntimeState(context)
        }
    }
}
