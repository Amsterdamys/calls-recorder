package local.recorder.callrec

import android.content.Context
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.os.Handler
import android.os.Looper
import java.net.InetAddress
import java.net.NetworkInterface
import java.net.ServerSocket
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger

/**
 * Finds the ports Wireless debugging listens on. Android picks new random ports every time
 * and only announces them on the local network, so this is how the app learns them.
 * Other phones on the same Wi-Fi announce the same services; only this phone's count.
 */
class Mdns(c: Context, private val type: String, private val onPort: (Int) -> Unit) {
    private val nsd = c.getSystemService(NsdManager::class.java)
    private val main = Handler(Looper.getMainLooper())
    @Volatile private var running = false
    @Volatile private var name: String? = null
    private val discovery = object : NsdManager.DiscoveryListener {
        override fun onDiscoveryStarted(serviceType: String) {}
        override fun onStartDiscoveryFailed(serviceType: String, errorCode: Int) { running = false }
        override fun onDiscoveryStopped(serviceType: String) {}
        override fun onStopDiscoveryFailed(serviceType: String, errorCode: Int) {}
        override fun onServiceFound(info: NsdServiceInfo) { resolve(info, 0) }
        override fun onServiceLost(info: NsdServiceInfo) {
            if (info.serviceName == name) { name = null; onPort(-1) }
        }
    }

    private fun resolve(info: NsdServiceInfo, attempt: Int) {
        if (!running) return
        try {
            @Suppress("DEPRECATION")
            nsd.resolveService(info, object : NsdManager.ResolveListener {
                override fun onResolveFailed(i: NsdServiceInfo, errorCode: Int) {
                    // Only one resolve may run at a time; another phone's service may be in the way.
                    if (attempt < 8) main.postDelayed({ resolve(info, attempt + 1) }, 350)
                }

                override fun onServiceResolved(i: NsdServiceInfo) {
                    @Suppress("DEPRECATION")
                    val host = i.host
                    if (running && isThisPhone(host) && isListening(i.port)) {
                        name = i.serviceName
                        onPort(i.port)
                    }
                }
            })
        } catch (_: Throwable) {
            if (attempt < 8) main.postDelayed({ resolve(info, attempt + 1) }, 350)
        }
    }

    fun start() {
        if (running) return
        running = true
        try {
            nsd.discoverServices(type, NsdManager.PROTOCOL_DNS_SD, discovery)
        } catch (_: Throwable) {
            running = false
        }
    }

    fun stop() {
        if (!running) return
        running = false
        try { nsd.stopServiceDiscovery(discovery) } catch (_: Throwable) { }
    }

    companion object {
        const val PAIRING = "_adb-tls-pairing._tcp"
        const val CONNECT = "_adb-tls-connect._tcp"

        /** Waits for the first port of this phone, or returns -1. */
        fun find(c: Context, type: String, timeoutMs: Long): Int {
            val port = AtomicInteger(-1)
            val latch = CountDownLatch(1)
            val m = Mdns(c, type) { p -> if (p > 0) { port.set(p); latch.countDown() } }
            m.start()
            try { latch.await(timeoutMs, TimeUnit.MILLISECONDS) } finally { m.stop() }
            return port.get()
        }

        private fun isThisPhone(host: InetAddress?): Boolean = try {
            host != null && (host.isLoopbackAddress || NetworkInterface.getByInetAddress(host) != null)
        } catch (_: Throwable) { false }

        /** A stale announcement points at a port nobody holds; taking it ourselves would succeed. */
        private fun isListening(port: Int): Boolean = try {
            ServerSocket(port).close(); false
        } catch (_: Throwable) { true }
    }
}
