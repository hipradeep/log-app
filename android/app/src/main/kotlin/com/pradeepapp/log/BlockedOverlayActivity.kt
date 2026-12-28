package com.pradeepapp.log

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import android.widget.Button
import android.widget.TextView

class BlockedOverlayActivity : Activity() {

    companion object {
        const val EXTRA_TYPE = "extra_type"
        const val EXTRA_TARGET = "extra_target"
        const val EXTRA_COUNT = "extra_count"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_blocked_overlay)
        bindIntent(intent)

        findViewById<Button>(R.id.btn_go_home).setOnClickListener {
            val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_HOME)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK
            }
            startActivity(homeIntent)
            finish()
        }

        findViewById<Button>(R.id.btn_open_log).setOnClickListener {
            val openLog = Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra("open_url_blocker", true)
            }
            startActivity(openLog)
            finish()
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        bindIntent(intent)
    }

    private fun bindIntent(intent: Intent?) {
        val type = intent?.getStringExtra(EXTRA_TYPE) ?: "url"
        val target = intent?.getStringExtra(EXTRA_TARGET) ?: "Distraction"
        val count = intent?.getIntExtra(EXTRA_COUNT, BlockerPrefs.getBlockedTodayCount(this)) ?: 1

        val titleView = findViewById<TextView>(R.id.blocked_title)
        val targetView = findViewById<TextView>(R.id.blocked_target)
        val countView = findViewById<TextView>(R.id.blocked_count)

        titleView.text = if (type == "app") "App Blocked" else "Website Blocked"
        targetView.text = target
        countView.text = if (count == 1) {
            "1 distraction blocked today"
        } else {
            "$count distractions blocked today"
        }
    }
}
