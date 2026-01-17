package com.payguinee.pay_guinee

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.telecom.TelecomManager
import android.telephony.SubscriptionInfo
import android.telephony.SubscriptionManager
import android.telephony.TelephonyManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.plugin.common.PluginRegistry

class UssdPlugin : FlutterPlugin, MethodCallHandler, ActivityAware, PluginRegistry.RequestPermissionsResultListener {
    private lateinit var channel: MethodChannel
    private var context: Context? = null
    private var activity: android.app.Activity? = null
    private var pendingResult: Result? = null
    private var pendingUssdCode: String? = null
    private var pendingSlotIndex: Int? = null

    companion object {
        private const val CHANNEL_NAME = "com.payguinee/ussd"
        private const val PERMISSION_REQUEST_CODE = 1001

        // Guinea MCC (Mobile Country Code)
        private const val GUINEA_MCC = "611"

        // Guinea MNC codes
        private const val ORANGE_MNC = "01" // Orange Guinea
        private const val MTN_MNC = "02"    // MTN Guinea (Areeba)
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, CHANNEL_NAME)
        channel.setMethodCallHandler(this)
        context = binding.applicationContext
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        context = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "launchUssd" -> {
                val ussdCode = call.argument<String>("ussdCode")
                if (ussdCode == null) {
                    result.error("INVALID_ARGUMENT", "USSD code is required", null)
                    return
                }
                launchUssd(ussdCode, null, result)
            }
            "launchUssdOnSim" -> {
                val ussdCode = call.argument<String>("ussdCode")
                val slotIndex = call.argument<Int>("slotIndex")
                if (ussdCode == null) {
                    result.error("INVALID_ARGUMENT", "USSD code is required", null)
                    return
                }
                launchUssd(ussdCode, slotIndex, result)
            }
            "isSupported" -> {
                result.success(isUssdSupported())
            }
            "getSimCards" -> {
                getSimCards(result)
            }
            "hasPermission" -> {
                result.success(hasCallPhonePermission())
            }
            "requestPermission" -> {
                requestPermission(result)
            }
            else -> result.notImplemented()
        }
    }

    private fun isUssdSupported(): Boolean {
        return context?.packageManager?.hasSystemFeature(PackageManager.FEATURE_TELEPHONY) == true
    }

    private fun hasCallPhonePermission(): Boolean {
        return context?.let {
            ContextCompat.checkSelfPermission(it, Manifest.permission.CALL_PHONE) == PackageManager.PERMISSION_GRANTED
        } ?: false
    }

    private fun hasReadPhoneStatePermission(): Boolean {
        return context?.let {
            ContextCompat.checkSelfPermission(it, Manifest.permission.READ_PHONE_STATE) == PackageManager.PERMISSION_GRANTED
        } ?: false
    }

    private fun requestPermission(result: Result) {
        val act = activity
        if (act == null) {
            result.error("NO_ACTIVITY", "Activity not available", null)
            return
        }

        pendingResult = result

        val permissions = mutableListOf(Manifest.permission.CALL_PHONE)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            permissions.add(Manifest.permission.READ_PHONE_STATE)
        }

        ActivityCompat.requestPermissions(
            act,
            permissions.toTypedArray(),
            PERMISSION_REQUEST_CODE
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ): Boolean {
        if (requestCode == PERMISSION_REQUEST_CODE) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingResult?.success(granted)
            pendingResult = null

            // If we had a pending USSD launch, execute it now
            if (granted && pendingUssdCode != null) {
                launchUssdInternal(pendingUssdCode!!, pendingSlotIndex)
            }
            pendingUssdCode = null
            pendingSlotIndex = null
            return true
        }
        return false
    }

    private fun launchUssd(ussdCode: String, slotIndex: Int?, result: Result) {
        if (!hasCallPhonePermission()) {
            // Store for later execution after permission granted
            pendingUssdCode = ussdCode
            pendingSlotIndex = slotIndex

            // Fall back to ACTION_DIAL if no permission
            launchUssdFallback(ussdCode, result)
            return
        }

        try {
            launchUssdInternal(ussdCode, slotIndex)
            result.success(mapOf(
                "success" to true,
                "method" to "direct",
                "ussdCode" to ussdCode
            ))
        } catch (e: Exception) {
            // Fall back to ACTION_DIAL
            launchUssdFallback(ussdCode, result)
        }
    }

    @SuppressLint("MissingPermission")
    private fun launchUssdInternal(ussdCode: String, slotIndex: Int?) {
        val ctx = context ?: throw IllegalStateException("Context not available")

        // Encode USSD code for URI (# becomes %23)
        val encodedUssd = Uri.encode(ussdCode)
        val ussdUri = Uri.parse("tel:$encodedUssd")

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && slotIndex != null) {
            // Use TelecomManager for specific SIM slot (Android 8+)
            val telecomManager = ctx.getSystemService(Context.TELECOM_SERVICE) as? TelecomManager
            val phoneAccountHandles = telecomManager?.callCapablePhoneAccounts

            if (phoneAccountHandles != null && slotIndex < phoneAccountHandles.size) {
                val intent = Intent(Intent.ACTION_CALL, ussdUri)
                intent.putExtra(TelecomManager.EXTRA_PHONE_ACCOUNT_HANDLE, phoneAccountHandles[slotIndex])
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                ctx.startActivity(intent)
                return
            }
        }

        // Default: Launch with ACTION_CALL
        val intent = Intent(Intent.ACTION_CALL, ussdUri)
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        ctx.startActivity(intent)
    }

    private fun launchUssdFallback(ussdCode: String, result: Result) {
        try {
            val ctx = context ?: throw IllegalStateException("Context not available")

            // Encode USSD code for URI
            val encodedUssd = Uri.encode(ussdCode)
            val ussdUri = Uri.parse("tel:$encodedUssd")

            // Use ACTION_DIAL (doesn't require permission)
            val intent = Intent(Intent.ACTION_DIAL, ussdUri)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            ctx.startActivity(intent)

            result.success(mapOf(
                "success" to true,
                "method" to "dial",
                "ussdCode" to ussdCode,
                "message" to "Appuyez sur le bouton d'appel pour exécuter"
            ))
        } catch (e: Exception) {
            result.error("LAUNCH_ERROR", "Impossible de lancer le code USSD: ${e.message}", null)
        }
    }

    @SuppressLint("MissingPermission")
    private fun getSimCards(result: Result) {
        val ctx = context
        if (ctx == null) {
            result.error("NO_CONTEXT", "Context not available", null)
            return
        }

        if (!hasReadPhoneStatePermission()) {
            result.success(emptyList<Map<String, Any?>>())
            return
        }

        val simCards = mutableListOf<Map<String, Any?>>()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP_MR1) {
            val subscriptionManager = ctx.getSystemService(Context.TELEPHONY_SUBSCRIPTION_SERVICE) as? SubscriptionManager
            val subscriptions = subscriptionManager?.activeSubscriptionInfoList ?: emptyList()

            for (info in subscriptions) {
                val simInfo = parseSubscriptionInfo(info)
                simCards.add(simInfo)
            }
        } else {
            // Fallback for older devices
            val telephonyManager = ctx.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
            if (telephonyManager != null) {
                val simInfo = mapOf(
                    "slotIndex" to 0,
                    "displayName" to (telephonyManager.simOperatorName ?: "SIM"),
                    "carrierName" to (telephonyManager.simOperatorName ?: "Unknown"),
                    "mcc" to telephonyManager.simOperator?.take(3),
                    "mnc" to telephonyManager.simOperator?.drop(3),
                    "isOrange" to false,
                    "isMtn" to false
                )
                simCards.add(simInfo)
            }
        }

        result.success(simCards)
    }

    @SuppressLint("MissingPermission")
    private fun parseSubscriptionInfo(info: SubscriptionInfo): Map<String, Any?> {
        val mcc = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            info.mccString
        } else {
            @Suppress("DEPRECATION")
            info.mcc.toString().padStart(3, '0')
        }

        val mnc = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            info.mncString
        } else {
            @Suppress("DEPRECATION")
            info.mnc.toString().padStart(2, '0')
        }

        val isGuinea = mcc == GUINEA_MCC
        val isOrange = isGuinea && mnc == ORANGE_MNC
        val isMtn = isGuinea && mnc == MTN_MNC

        return mapOf(
            "slotIndex" to info.simSlotIndex,
            "subscriptionId" to info.subscriptionId,
            "displayName" to info.displayName?.toString(),
            "carrierName" to info.carrierName?.toString(),
            "number" to info.number,
            "mcc" to mcc,
            "mnc" to mnc,
            "countryIso" to info.countryIso,
            "isGuinea" to isGuinea,
            "isOrange" to isOrange,
            "isMtn" to isMtn
        )
    }
}
