package com.pradeepapp.log

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class FocusBlockEndReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        BlockerPrefs.setFocusSessionActive(context, false, 0L)
        BlockerManager.syncRuntimeState(context)
    }
}
