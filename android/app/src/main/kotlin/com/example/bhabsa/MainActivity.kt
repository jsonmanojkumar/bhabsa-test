package com.example.bhabsa

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.provider.ContactsContract.CommonDataKinds.Phone
import android.telephony.PhoneNumberUtils
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var inviteResult: MethodChannel.Result? = null
    private var inviteMessage: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bhabsa/referral_contacts")
            .setMethodCallHandler { call, result ->
                val message = call.arguments as? String
                when {
                    call.method != "invite" -> result.notImplemented()
                    message.isNullOrBlank() -> result.error("missing_message", "Referral message is unavailable.", null)
                    inviteResult != null -> result.error("busy", "The contact picker is already open.", null)
                    else -> {
                        inviteResult = result
                        inviteMessage = message
                        try {
                            startActivityForResult(Intent(Intent.ACTION_PICK).setType(Phone.CONTENT_TYPE), PICK_PHONE)
                        } catch (_: ActivityNotFoundException) {
                            finishInvite("No contact picker is available on this device.")
                        }
                    }
                }
            }
    }

    @Deprecated("Android activity result callback used by FlutterActivity")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK_PHONE || inviteResult == null) return
        if (resultCode != Activity.RESULT_OK) {
            finishInvite()
            return
        }

        val number = try {
            data?.data?.let { uri ->
                contentResolver.query(uri, arrayOf(Phone.NUMBER), null, null, null)?.use { cursor ->
                    if (cursor.moveToFirst()) cursor.getString(0) else null
                }
            }
        } catch (_: SecurityException) {
            null
        } catch (_: IllegalArgumentException) {
            null
        }
        val recipient = number?.let { PhoneNumberUtils.normalizeNumber(it) }
        if (recipient.isNullOrBlank()) {
            finishInvite("Choose a contact with a phone number.")
            return
        }
        try {
            startActivity(Intent(Intent.ACTION_SENDTO, Uri.fromParts("smsto", recipient, null)).apply {
                putExtra("sms_body", inviteMessage)
            })
            finishInvite()
        } catch (_: ActivityNotFoundException) {
            finishInvite("No messaging app is available on this device.")
        }
    }

    private fun finishInvite(error: String? = null) {
        val result = inviteResult
        inviteResult = null
        inviteMessage = null
        if (error == null) result?.success(null) else result?.error("invite_unavailable", error, null)
    }

    private companion object {
        const val PICK_PHONE = 4081
    }
}
