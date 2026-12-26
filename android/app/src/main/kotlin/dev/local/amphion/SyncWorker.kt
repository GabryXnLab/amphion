package dev.local.amphion

import android.app.ForegroundServiceStartNotAllowedException
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import androidx.work.ForegroundInfo
import androidx.work.Worker
import androidx.work.WorkerParameters
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Worker globale di sincronizzazione che esegue l'entrypoint headless
 * `backgroundSyncMain` in Dart, promuovendosi a foreground service `dataSync`.
 *
 * `androidx.work:work-runtime:2.10.2` gestisce `onTimeout` su Android 15/16
 * quando la quota giornaliera `dataSync` si esaurisce, chiamando [onStopped].
 */
class SyncWorker(context: Context, parameters: WorkerParameters) :
    Worker(context, parameters) {

    private val main = Handler(Looper.getMainLooper())
    private val shouldRetry = AtomicBoolean(false)

    @Volatile
    private var progressChannel: MethodChannel? = null

    private var networkWatcher: NetworkWatcher? = null

    private val cancelReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == ACTION_CANCEL) {
                notifyDartCancel()
            }
        }
    }

    override fun doWork(): Result {
        val foreground = tryPromoteToForeground()
        registerCancelReceiver()
        activeWorker = this

        val finished = CountDownLatch(1)
        var engine: FlutterEngine? = null
        main.post {
            try {
                val loader = FlutterInjector.instance().flutterLoader()
                loader.startInitialization(applicationContext)
                loader.ensureInitializationComplete(applicationContext, null)
                val started = FlutterEngine(applicationContext)
                engine = started
                val messenger = started.dartExecutor.binaryMessenger
                networkWatcher = NetworkWatcher(messenger, applicationContext)
                progressChannel = MethodChannel(messenger, PROGRESS_CHANNEL).apply {
                    setMethodCallHandler { call, result ->
                        when (call.method) {
                            "progress" -> {
                                val title = call.argument<String>("title") ?: DEFAULT_TITLE
                                val text = call.argument<String>("text") ?: DEFAULT_TEXT
                                val current = call.argument<Int>("current") ?: 0
                                val total = call.argument<Int>("total") ?: 0
                                updateNotification(title, text, current, total)
                                result.success(null)
                            }
                            "done" -> {
                                shouldRetry.set(false)
                                result.success(null)
                                finished.countDown()
                            }
                            "retry" -> {
                                shouldRetry.set(true)
                                result.success(null)
                                finished.countDown()
                            }
                            "cancel" -> {
                                notifyDartCancel()
                                result.success(null)
                            }
                            else -> result.notImplemented()
                        }
                    }
                }
                started.dartExecutor.executeDartEntrypoint(
                    DartExecutor.DartEntrypoint(loader.findAppBundlePath(), ENTRYPOINT),
                )
            } catch (_: Throwable) {
                finished.countDown()
            }
        }

        // In foreground lasciamo al massimo 3 ore per sessione; in background 9 minuti
        // per restare sotto il limite di 10 minuti di WorkManager.
        val completedInTime = finished.await(if (foreground) 3L * 60 else 9L, TimeUnit.MINUTES)

        activeWorker = null
        unregisterCancelReceiver()
        main.post {
            progressChannel?.setMethodCallHandler(null)
            progressChannel = null
            networkWatcher?.dispose()
            networkWatcher = null
            engine?.destroy()
        }

        return when {
            isStopped -> Result.success()
            shouldRetry.get() -> Result.retry()
            !completedInTime -> Result.retry()
            else -> Result.success()
        }
    }

    override fun onStopped() {
        notifyDartCancel()
    }

    private fun notifyDartCancel() {
        main.post { progressChannel?.invokeMethod("cancel", null) }
    }

    private fun tryPromoteToForeground(): Boolean {
        return try {
            setForegroundAsync(buildForegroundInfo(DEFAULT_TITLE, DEFAULT_TEXT, 0, 0)).get()
            true
        } catch (_: ForegroundServiceStartNotAllowedException) {
            false
        } catch (_: Throwable) {
            false
        }
    }

    private fun registerCancelReceiver() {
        val filter = IntentFilter(ACTION_CANCEL)
        ContextCompat.registerReceiver(
            applicationContext,
            cancelReceiver,
            filter,
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )
    }

    private fun unregisterCancelReceiver() {
        runCatching { applicationContext.unregisterReceiver(cancelReceiver) }
    }

    private fun ensureNotificationChannel(manager: NotificationManager) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    NOTIFICATION_CHANNEL,
                    "Sincronizzazione",
                    NotificationManager.IMPORTANCE_LOW,
                ).apply {
                    description = "Stato e avanzamento della sincronizzazione con Google Drive."
                },
            )
        }
    }

    private fun buildNotification(
        title: String,
        text: String,
        current: Int,
        total: Int,
    ): Notification {
        val manager = applicationContext.getSystemService(NotificationManager::class.java)
        ensureNotificationChannel(manager)
        val cancelIntent = Intent(ACTION_CANCEL).setPackage(applicationContext.packageName)
        val cancelPending = PendingIntent.getBroadcast(
            applicationContext,
            0,
            cancelIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(applicationContext, NOTIFICATION_CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(applicationContext)
        }
        builder
            .setSmallIcon(android.R.drawable.stat_notify_sync)
            .setContentTitle(title)
            .setContentText(text)
            .setOngoing(true)
            .addAction(
                Notification.Action.Builder(
                    null,
                    "Annulla",
                    cancelPending,
                ).build(),
            )
        if (total > 0) {
            builder.setProgress(total, current.coerceIn(0, total), false)
        } else {
            builder.setProgress(0, 0, true)
        }
        return builder.build()
    }

    private fun buildForegroundInfo(
        title: String,
        text: String,
        current: Int,
        total: Int,
    ): ForegroundInfo {
        val notification = buildNotification(title, text, current, total)
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ForegroundInfo(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
            )
        } else {
            ForegroundInfo(NOTIFICATION_ID, notification)
        }
    }

    private fun updateNotification(title: String, text: String, current: Int, total: Int) {
        val manager = applicationContext.getSystemService(NotificationManager::class.java)
        runCatching {
            manager.notify(NOTIFICATION_ID, buildNotification(title, text, current, total))
        }
    }

    companion object {
        const val PROGRESS_CHANNEL = "amphion/sync-progress"
        private const val ENTRYPOINT = "backgroundSyncMain"
        private const val NOTIFICATION_CHANNEL = "amphion_sync"
        private const val NOTIFICATION_ID = 1001
        private const val ACTION_CANCEL = "dev.local.amphion.ACTION_CANCEL_SYNC"
        private const val DEFAULT_TITLE = "Sincronizzazione con Drive"
        private const val DEFAULT_TEXT = "Amphion sta allineando le cartelle..."

        @Volatile
        private var activeWorker: SyncWorker? = null

        fun requestCancel() {
            activeWorker?.notifyDartCancel()
        }
    }
}
