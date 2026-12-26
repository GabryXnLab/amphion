package dev.local.amphion

import android.content.Context
import androidx.work.BackoffPolicy
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequest
import androidx.work.PeriodicWorkRequest
import androidx.work.WorkManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.TimeUnit

/**
 * Pianificatore globale unico per la sincronizzazione in background.
 *
 * Un solo worker WorkManager esegue tutte le coppie scadute in serie, così
 * il consumo di batteria e la quota `dataSync` (6h/24h su Android 15/16)
 * restano controllabili da un punto unico.
 */
class SyncScheduler(messenger: BinaryMessenger, private val context: Context) :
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
            "schedule" -> {
                val intervalMinutes = call.argument<Int>("intervalMinutes") ?: 0
                val wifiOnly = call.argument<Boolean>("wifiOnly") ?: true
                val requiresCharging = call.argument<Boolean>("requiresCharging") ?: false
                val requiresBatteryNotLow = call.argument<Boolean>("requiresBatteryNotLow") ?: true
                val backoffSeconds = (call.argument<Int>("backoffSeconds") ?: DEFAULT_BACKOFF_SECONDS).toLong()
                if (intervalMinutes >= MIN_PERIODIC_MINUTES) {
                    enqueuePeriodic(
                        context = context,
                        intervalMinutes = intervalMinutes.toLong(),
                        wifiOnly = wifiOnly,
                        requiresCharging = requiresCharging,
                        requiresBatteryNotLow = requiresBatteryNotLow,
                        backoffSeconds = backoffSeconds,
                    )
                } else {
                    enqueueOneTime(
                        context = context,
                        delayMinutes = intervalMinutes.coerceAtLeast(0).toLong(),
                        wifiOnly = wifiOnly,
                        requiresCharging = requiresCharging,
                        requiresBatteryNotLow = requiresBatteryNotLow,
                        backoffSeconds = backoffSeconds,
                        policy = ExistingWorkPolicy.REPLACE,
                    )
                }
                result.success(null)
            }
            "runNow" -> {
                val wifiOnly = call.argument<Boolean>("wifiOnly") ?: false
                val requiresCharging = call.argument<Boolean>("requiresCharging") ?: false
                val requiresBatteryNotLow = call.argument<Boolean>("requiresBatteryNotLow") ?: false
                val backoffSeconds = (call.argument<Int>("backoffSeconds") ?: DEFAULT_BACKOFF_SECONDS).toLong()
                enqueueOneTime(
                    context = context,
                    delayMinutes = 0L,
                    wifiOnly = wifiOnly,
                    requiresCharging = requiresCharging,
                    requiresBatteryNotLow = requiresBatteryNotLow,
                    backoffSeconds = backoffSeconds,
                    policy = ExistingWorkPolicy.KEEP,
                )
                result.success(null)
            }
            "cancel" -> {
                val wm = WorkManager.getInstance(context)
                wm.cancelUniqueWork(PERIODIC_WORK_NAME)
                wm.cancelUniqueWork(ONE_TIME_WORK_NAME)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    companion object {
        const val CHANNEL = "amphion/sync-schedule"
        const val PERIODIC_WORK_NAME = "amphion.sync.periodic"
        const val ONE_TIME_WORK_NAME = "amphion.sync.onetime"
        private const val MIN_PERIODIC_MINUTES = 15
        private const val DEFAULT_BACKOFF_SECONDS = 30

        private fun buildConstraints(
            wifiOnly: Boolean,
            requiresCharging: Boolean,
            requiresBatteryNotLow: Boolean,
        ): Constraints = Constraints.Builder()
            .setRequiredNetworkType(
                if (wifiOnly) NetworkType.UNMETERED else NetworkType.CONNECTED,
            )
            .setRequiresCharging(requiresCharging)
            .setRequiresBatteryNotLow(requiresBatteryNotLow)
            .build()

        fun enqueuePeriodic(
            context: Context,
            intervalMinutes: Long,
            wifiOnly: Boolean,
            requiresCharging: Boolean,
            requiresBatteryNotLow: Boolean,
            backoffSeconds: Long = DEFAULT_BACKOFF_SECONDS.toLong(),
        ) {
            val clampedInterval = intervalMinutes.coerceAtLeast(MIN_PERIODIC_MINUTES.toLong())
            val request = PeriodicWorkRequest.Builder(
                SyncWorker::class.java,
                clampedInterval,
                TimeUnit.MINUTES,
            )
                .setConstraints(
                    buildConstraints(wifiOnly, requiresCharging, requiresBatteryNotLow),
                )
                .setBackoffCriteria(
                    BackoffPolicy.EXPONENTIAL,
                    backoffSeconds.coerceAtLeast(10L),
                    TimeUnit.SECONDS,
                )
                .build()
            WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                PERIODIC_WORK_NAME,
                ExistingPeriodicWorkPolicy.UPDATE,
                request,
            )
        }

        fun enqueueOneTime(
            context: Context,
            delayMinutes: Long,
            wifiOnly: Boolean,
            requiresCharging: Boolean,
            requiresBatteryNotLow: Boolean,
            backoffSeconds: Long = DEFAULT_BACKOFF_SECONDS.toLong(),
            policy: ExistingWorkPolicy = ExistingWorkPolicy.REPLACE,
        ) {
            val builder = OneTimeWorkRequest.Builder(SyncWorker::class.java)
                .setConstraints(
                    buildConstraints(wifiOnly, requiresCharging, requiresBatteryNotLow),
                )
                .setBackoffCriteria(
                    BackoffPolicy.EXPONENTIAL,
                    backoffSeconds.coerceAtLeast(10L),
                    TimeUnit.SECONDS,
                )
            if (delayMinutes > 0L) {
                builder.setInitialDelay(delayMinutes, TimeUnit.MINUTES)
            }
            WorkManager.getInstance(context).enqueueUniqueWork(
                ONE_TIME_WORK_NAME,
                policy,
                builder.build(),
            )
        }
    }
}
