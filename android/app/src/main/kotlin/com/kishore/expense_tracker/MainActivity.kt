package com.kishore.expense_tracker

import android.content.ContentResolver
import android.database.Cursor
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.kishore.expense_tracker/sms"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSMS" -> {
                        val sms = getSMSFromDevice()
                        result.success(sms)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun getSMSFromDevice(): List<Map<String, Any>> {
        val smsList = mutableListOf<Map<String, Any>>()

        try {
            val contentResolver: ContentResolver = contentResolver
            // Query SMS from SIM1 only (sim_id = 0)
            val cursor: Cursor? = contentResolver.query(
                Uri.parse("content://sms/inbox"),
                arrayOf("_id", "address", "body", "date"),
                "sim_id = ?",  // Filter for SIM1 only
                arrayOf("0"),  // SIM1 has id 0
                "date DESC"
            )

            cursor?.use {
                val addressIndex = it.getColumnIndex("address")
                val bodyIndex = it.getColumnIndex("body")
                val dateIndex = it.getColumnIndex("date")

                while (it.moveToNext()) {
                    val sender = it.getString(addressIndex) ?: "Unknown"
                    val body = it.getString(bodyIndex) ?: ""
                    val timestamp = it.getLong(dateIndex)

                    smsList.add(
                        mapOf(
                            "sender" to sender,
                            "body" to body,
                            "timestamp" to timestamp
                        )
                    )
                }
            }

            android.util.Log.d("SMS", "Retrieved ${smsList.size} SMS messages")
        } catch (e: Exception) {
            android.util.Log.e("SMS", "Error reading SMS: ${e.message}")
        }

        return smsList
    }
}
