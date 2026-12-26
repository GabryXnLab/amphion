package dev.local.amphion

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Activity principale di Amphion: collega i canali piattaforma per
 * pianificazione sync in background, progresso/annullamento e stato di rete.
 */
class MainActivity : FlutterActivity() {
    private var syncScheduler: SyncScheduler? = null
    private var networkWatcher: NetworkWatcher? = null
    private var progressChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        syncScheduler = SyncScheduler(messenger, applicationContext)
        networkWatcher = NetworkWatcher(messenger, applicationContext)
        progressChannel = MethodChannel(messenger, SyncWorker.PROGRESS_CHANNEL).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "cancel" -> {
                        SyncWorker.requestCancel()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        syncScheduler?.dispose()
        syncScheduler = null
        networkWatcher?.dispose()
        networkWatcher = null
        progressChannel?.setMethodCallHandler(null)
        progressChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
