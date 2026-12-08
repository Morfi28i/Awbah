package app.sakina.app

import android.content.Context
import android.content.Intent
import com.google.android.gms.wearable.CapabilityClient
import com.google.android.gms.wearable.MessageEvent
import com.google.android.gms.wearable.PutDataMapRequest
import com.google.android.gms.wearable.Wearable
import com.google.android.gms.wearable.WearableListenerService

/** Phone ⇄ watch over the Wearable Data Layer. State goes out as one data item; «صلّيت» comes back as a message. */
object WearSync {
    const val STATE = "/sakina/state"
    const val PRAYED = "/sakina/prayed"
    const val HELLO = "/sakina/hello"
    const val ADHAN = "/sakina/adhan"
    private val VALID_PRAYERS = setOf("fajr", "dhuhr", "asr", "maghrib", "isha")
    private const val MAX_PRAYED_BYTES = 16
    internal const val MAX_HELLO_BYTES = 64

    /** Validates and normalizes an incoming Wear OS prayed payload (bounded UTF-8, obligatory prayer key only). */
    internal fun parsePrayedPayload(data: ByteArray?): String? {
        if (data == null || data.isEmpty() || data.size > MAX_PRAYED_BYTES) return null
        val raw = String(data, Charsets.UTF_8).trim()
        val prayer = raw.removePrefix("adhan:")
        return if (prayer in VALID_PRAYERS) prayer else null
    }

    /** Whether AWBAH's watch app was reachable last time we looked (cached: the adhan can't wait for a lookup). */
    fun watchApp(ctx: Context) = ctx.getSharedPreferences(Adhan.PREFS, Context.MODE_PRIVATE).getBoolean("watch_app", false)

    private fun checkWatch(ctx: Context) {
        try {
            Wearable.getCapabilityClient(ctx).getCapability("sakina_watch", CapabilityClient.FILTER_REACHABLE).addOnSuccessListener { info ->
                ctx.getSharedPreferences(Adhan.PREFS, Context.MODE_PRIVATE).edit().putBoolean("watch_app", info.nodes.isNotEmpty()).apply()
            }
        } catch (_: Exception) {}
    }

    /** The adhan is ringing on the phone: AWBAH on the watch shows its own alert. */
    fun adhanNow(ctx: Context, prayer: String) {
        if (prayer !in VALID_PRAYERS) return
        try {
            Wearable.getCapabilityClient(ctx).getCapability("sakina_watch", CapabilityClient.FILTER_REACHABLE).addOnSuccessListener { info ->
                for (n in info.nodes) Wearable.getMessageClient(ctx).sendMessage(n.id, ADHAN, prayer.toByteArray(Charsets.UTF_8))
            }
        } catch (_: Exception) {}
    }

    fun send(ctx: Context, json: String) {
        checkWatch(ctx)
        ctx.getSharedPreferences(Adhan.PREFS, Context.MODE_PRIVATE).edit().putString("wear_state", json).apply()
        try {
            val req = PutDataMapRequest.create(STATE).apply {
                dataMap.putString("json", json)
                dataMap.putLong("at", System.currentTimeMillis())
            }.asPutDataRequest().setUrgent()
            Wearable.getDataClient(ctx).putDataItem(req)
        } catch (_: Exception) {
            // no Play services / no watch: nothing to do
        }
    }
}

class WearListener : WearableListenerService() {
    override fun onMessageReceived(e: MessageEvent) {
        when (e.path) {
            WearSync.PRAYED -> {
                val prayer = WearSync.parsePrayedPayload(e.data) ?: return
                Adhan.inbox(this, "prayed", prayer)
            }
            WearSync.HELLO -> {
                if (e.data.size > WearSync.MAX_HELLO_BYTES) return
                getSharedPreferences(Adhan.PREFS, MODE_PRIVATE).getString("wear_state", null)?.let { WearSync.send(this, it) }
            }
        }
    }
}
