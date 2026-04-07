package com.example.sms_reader_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.telephony.SmsMessage
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel

class MainActivity : FlutterActivity() {

    private val SMS_EVENT_CHANNEL = "com.example.sms_reader_app/sms_listener"
    private var smsReceiver: BroadcastReceiver? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, SMS_EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {

                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    smsReceiver = object : BroadcastReceiver() {
                        override fun onReceive(context: Context?, intent: Intent?) {
                            if (intent?.action == "android.provider.Telephony.SMS_RECEIVED") {
                                val bundle = intent.extras ?: return
                                val pdus = bundle.get("pdus") as? Array<*> ?: return
                                val format = bundle.getString("format")

                                for (pdu in pdus) {
                                    val sms = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                        SmsMessage.createFromPdu(pdu as ByteArray, format)
                                    } else {
                                        @Suppress("DEPRECATION")
                                        SmsMessage.createFromPdu(pdu as ByteArray)
                                    }

                                    val data = mapOf(
                                        "address" to (sms.originatingAddress ?: ""),
                                        "body" to (sms.messageBody ?: ""),
                                        "date" to System.currentTimeMillis().toString()
                                    )
                                    events?.success(data)
                                }
                            }
                        }
                    }

                    val filter = IntentFilter("android.provider.Telephony.SMS_RECEIVED")
                    filter.priority = 999
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        registerReceiver(smsReceiver, filter, Context.RECEIVER_EXPORTED)
                    } else {
                        registerReceiver(smsReceiver, filter)
                    }
                }

                override fun onCancel(arguments: Any?) {
                    smsReceiver?.let { unregisterReceiver(it) }
                    smsReceiver = null
                }
            })
    }

    override fun onDestroy() {
        smsReceiver?.let { unregisterReceiver(it) }
        super.onDestroy()
    }
}
