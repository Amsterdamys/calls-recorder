package local.recorder.callrec

import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.net.InetAddress
import java.net.NetworkInterface
import java.net.ServerSocket
import java.net.Socket
import java.util.concurrent.CopyOnWriteArrayList

class WireTest {
    private val seen = CopyOnWriteArrayList<String>()
    private var server: Wire.Server? = null

    private fun serve(token: String = "secret"): Int {
        val s = Wire.Server(0, token) { cmd, arg -> seen.add("$cmd|$arg"); "re:$cmd:$arg" }
        s.start()
        server = s
        return s.port
    }

    @After fun stop() { server?.close() }

    @Test fun `a call with the right token gets the handler's answer`() {
        val port = serve()
        assertEquals("re:status:", Wire.call(port, "secret", "status"))
    }

    @Test fun `a call with a wrong token is refused and never reaches the handler`() {
        val port = serve()
        assertNull(Wire.call(port, "guess", "destroy"))
        assertTrue(seen.isEmpty())
    }

    @Test fun `an argument with line breaks and non-latin text arrives unchanged`() {
        val port = serve()
        val arg = "{\"dir\":\"/sdcard/Записи\"}\nsecond line\r\n"
        assertEquals("re:configure:$arg", Wire.call(port, "secret", "configure", arg))
    }

    @Test fun `several calls in a row are all answered`() {
        val port = serve()
        repeat(5) { assertEquals("re:n:$it", Wire.call(port, "secret", "n", it.toString())) }
    }

    @Test fun `a call to a port nobody listens on returns null`() {
        val free = ServerSocket(0).use { it.localPort }
        assertNull(Wire.call(free, "secret", "status"))
    }

    @Test fun `a client that connects and stays silent does not block the next caller`() {
        val port = serve()
        Socket(InetAddress.getLoopbackAddress(), port).use {
            assertEquals("re:status:", Wire.call(port, "secret", "status"))
        }
    }

    @Test fun `the server cannot be reached from another network address of the machine`() {
        val port = serve()
        val other = NetworkInterface.getNetworkInterfaces().toList()
            .flatMap { it.inetAddresses.toList() }
            .firstOrNull { !it.isLoopbackAddress && !it.isLinkLocalAddress && it is java.net.Inet4Address }
            ?: return // no second address on this machine, nothing to check
        val reached = try { Socket().use { it.connect(java.net.InetSocketAddress(other, port), 500); true } } catch (_: Exception) { false }
        assertTrue("reachable on $other", !reached)
    }

    @Test fun `a huge length prefix from a stranger is refused`() {
        val port = serve()
        Socket(InetAddress.getLoopbackAddress(), port).use { s ->
            s.soTimeout = 3000
            java.io.DataOutputStream(s.getOutputStream()).apply { writeInt(Int.MAX_VALUE); flush() }
            assertEquals(-1, s.getInputStream().read())
        }
        assertEquals("re:status:", Wire.call(port, "secret", "status"))
    }
}
