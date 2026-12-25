package local.recorder.callrec

import java.io.Closeable
import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.IOException
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.ServerSocket
import java.net.Socket
import java.security.MessageDigest
import java.util.concurrent.Executors

/**
 * The channel between the app and the recording helper: one request and one answer per
 * connection, on the loopback address only. The helper runs as the shell user, so every
 * request carries a token that only the app and the helper it started know.
 */
object Wire {
    private const val MAX = 1 shl 20
    private val loopback: InetAddress get() = InetAddress.getByAddress(byteArrayOf(127, 0, 0, 1))

    /** Sends one request. Returns null when the helper cannot be reached or refuses the token. */
    fun call(port: Int, token: String, cmd: String, arg: String = "", timeoutMs: Int = 3000): String? {
        if (port <= 0) return null
        return try {
            Socket().use { s ->
                s.connect(InetSocketAddress(loopback, port), timeoutMs)
                s.soTimeout = timeoutMs
                val out = DataOutputStream(s.getOutputStream())
                write(out, token); write(out, cmd); write(out, arg)
                out.flush()
                val inp = DataInputStream(s.getInputStream())
                if (inp.readByte().toInt() != 1) null else read(inp)
            }
        } catch (_: IOException) {
            null
        }
    }

    private fun write(out: DataOutputStream, text: String) {
        val b = text.toByteArray(Charsets.UTF_8)
        out.writeInt(b.size)
        out.write(b)
    }

    private fun read(inp: DataInputStream): String {
        val n = inp.readInt()
        if (n < 0 || n > MAX) throw IOException("bad length $n")
        val b = ByteArray(n)
        inp.readFully(b)
        return String(b, Charsets.UTF_8)
    }

    /** Listens on the loopback address. Port 0 picks a free port; read [port] after construction. */
    class Server(port: Int, token: String, private val handler: (cmd: String, arg: String) -> String) : Closeable {
        private val socket = ServerSocket(port, 16, loopback)
        private val tokenBytes = token.toByteArray(Charsets.UTF_8)
        private val pool = Executors.newCachedThreadPool { r -> Thread(r, "callrec-wire").apply { isDaemon = true } }
        val port: Int = socket.localPort

        fun start() {
            Thread({
                while (!socket.isClosed) {
                    val client = try { socket.accept() } catch (_: IOException) { break }
                    pool.execute { serve(client) }
                }
            }, "callrec-wire-accept").apply { isDaemon = true }.start()
        }

        private fun serve(client: Socket) {
            try {
                client.use { s ->
                    s.soTimeout = 5000
                    val inp = DataInputStream(s.getInputStream())
                    val out = DataOutputStream(s.getOutputStream())
                    val given = read(inp).toByteArray(Charsets.UTF_8)
                    if (!MessageDigest.isEqual(given, tokenBytes)) {
                        out.writeByte(0); out.flush()
                        return
                    }
                    val cmd = read(inp)
                    val arg = read(inp)
                    val answer = handler(cmd, arg)
                    out.writeByte(1)
                    write(out, answer)
                    out.flush()
                }
            } catch (_: Throwable) {
                // A broken or hostile client only loses its own connection.
            }
        }

        override fun close() {
            try { socket.close() } catch (_: IOException) { }
            pool.shutdownNow()
        }
    }
}

/** The six-digit code Android shows under "Pair device with pairing code". */
object PairCode {
    enum class Failure { WRONG_CODE, SCREEN_CLOSED, OTHER }

    /** Sorts out what went wrong with a pairing attempt, from the error of the ADB library. */
    fun failure(t: Throwable): Failure = when {
        t is java.net.ConnectException || t.cause is java.net.ConnectException -> Failure.SCREEN_CLOSED
        t is IOException && t.message.orEmpty().contains("peer info") -> Failure.WRONG_CODE
        else -> Failure.OTHER
    }

    fun clean(text: String): String? {
        val digits = text.filter { !it.isWhitespace() && it != '-' }
        return if (digits.length == 6 && digits.all { it in '0'..'9' }) digits else null
    }
}

/** Finds open ports on the loopback address, for phones that do not announce the debugging port. */
object PortScan {
    fun open(first: Int, last: Int, skip: Int = 0): List<Int> {
        val found = java.util.concurrent.ConcurrentLinkedQueue<Int>()
        val threads = 8
        val pool = Executors.newFixedThreadPool(threads)
        val host = InetAddress.getByAddress(byteArrayOf(127, 0, 0, 1))
        for (t in 0 until threads) pool.execute {
            var p = first + t
            while (p <= last) {
                if (p != skip && p in 1..65535) {
                    try {
                        Socket().use { it.connect(InetSocketAddress(host, p), 200) }
                        found.add(p)
                    } catch (_: IOException) { }
                }
                p += threads
            }
        }
        pool.shutdown()
        pool.awaitTermination(30, java.util.concurrent.TimeUnit.SECONDS)
        pool.shutdownNow()
        return found.sorted()
    }
}
