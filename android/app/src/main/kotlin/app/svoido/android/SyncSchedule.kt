package app.svoido.android

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import androidx.work.BackoffPolicy
import androidx.work.Constraints
import androidx.work.Data
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequest
import androidx.work.WorkManager
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

object SyncSchedule {
    const val NAME = "svoido.periodic.disk"
    val running = AtomicBoolean()
    private fun prefs(context: Context) = context.getSharedPreferences(NAME, Context.MODE_PRIVATE)

    fun enabled(context: Context, account: String): Boolean =
        account.isNotBlank() && prefs(context).getString("owner", null) == account

    fun settings(context: Context, account: String): Map<String, String> = mapOf(
        "automatic" to enabled(context, account).toString(),
        "wifi" to prefs(context).getBoolean("wifi", true).toString(),
        "latest" to (prefs(context).getString("latest", "") ?: "")
    )

    fun markSuccess(context: Context) {
        prefs(context).edit().putLong("successAt", System.currentTimeMillis()).apply()
    }

    fun successAt(context: Context) = prefs(context).getLong("successAt", 0L)

    fun record(context: Context, account: String, outcome: String) {
        if (outcome == "ok") markSuccess(context)
        if (enabled(context, account)) prefs(context).edit().putString("latest", outcome).apply()
    }

    // An unmetered mobile connection is not Wi-Fi. Bind each transfer to the
    // verified network so Android cannot silently fall back to mobile data.
    fun network(context: Context): Network? {
        if (!prefs(context).getBoolean("wifi", true)) return null
        val manager = context.getSystemService(ConnectivityManager::class.java) ?: throw AccountError("wifi")
        val network = manager.activeNetwork ?: throw AccountError("wifi")
        val caps = manager.getNetworkCapabilities(network)
        if (caps == null || !caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ||
            !caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)) throw AccountError("wifi")
        return network
    }

    @Synchronized
    fun configure(context: Context, account: String, automatic: Boolean, wifi: Boolean) {
        require(!automatic || account.isNotEmpty())
        val work = WorkManager.getInstance(context)
        val edit = prefs(context).edit().putBoolean("wifi", wifi).remove("latest")
        if (automatic) {
            val request = PeriodicWorkRequest.Builder(SyncWorker::class.java, 15, TimeUnit.MINUTES)
                .setInitialDelay(15, TimeUnit.MINUTES)
                .setInputData(Data.Builder().putString("owner", account).build())
                .setConstraints(Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build())
                .setBackoffCriteria(BackoffPolicy.EXPONENTIAL, 1, TimeUnit.MINUTES)
                .build()
            work.enqueueUniquePeriodicWork(NAME, ExistingPeriodicWorkPolicy.UPDATE, request).result.get()
            check(edit.putString("owner", account).commit())
        } else {
            check(edit.remove("owner").commit())
            work.cancelUniqueWork(NAME).result.get()
        }
    }

    fun disable(context: Context) {
        configure(context, "", false, prefs(context).getBoolean("wifi", true))
    }
}
