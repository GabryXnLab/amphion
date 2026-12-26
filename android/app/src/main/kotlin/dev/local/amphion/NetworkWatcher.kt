package dev.local.amphion

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Rileva il tipo di rete corrente tramite [ConnectivityManager].
 *
 * Restituisce uno tra `wifi`, `cellular`, `offline`, `unknown` (in caso di
 * errore di lettura o trasporto non classificabile).
 */
class NetworkWatcher(messenger: BinaryMessenger, private val context: Context) :
    MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, CHANNEL)

    init {
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getNetworkType" -> result.success(currentNetworkType(context))
            else -> result.notImplemented()
        }
    }

    companion object {
        const val CHANNEL = "amphion/network"

        fun currentNetworkType(context: Context): String {
            return try {
                val cm = context.getSystemService(ConnectivityManager::class.java)
                    ?: return "unknown"
                val network = cm.activeNetwork ?: return "offline"
                val capabilities = cm.getNetworkCapabilities(network) ?: return "offline"
                if (!capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)) {
                    return "offline"
                }
                when {
                    capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ||
                        capabilities.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "wifi"
                    capabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "cellular"
                    else -> "unknown"
                }
            } catch (_: Throwable) {
                "unknown"
            }
        }
    }
}
