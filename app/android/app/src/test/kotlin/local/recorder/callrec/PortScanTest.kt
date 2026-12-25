package local.recorder.callrec

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.net.InetAddress
import java.net.ServerSocket

class PortScanTest {
    private val loopback = InetAddress.getByAddress(byteArrayOf(127, 0, 0, 1))
    private fun listen() = ServerSocket(0, 4, loopback)

    @Test fun `a port something listens on is found`() {
        listen().use { s ->
            assertTrue(s.localPort in PortScan.open(s.localPort - 20, s.localPort + 20))
        }
    }

    @Test fun `a port nobody listens on is not reported`() {
        val closed = listen().use { it.localPort }
        assertFalse(closed in PortScan.open(closed, closed))
    }

    @Test fun `the port to skip is left out even when it is open`() {
        listen().use { s ->
            assertFalse(s.localPort in PortScan.open(s.localPort - 20, s.localPort + 20, skip = s.localPort))
        }
    }

    @Test fun `two open ports far apart are both found, lowest first`() {
        listen().use { a ->
            listen().use { b ->
                val lo = minOf(a.localPort, b.localPort)
                val hi = maxOf(a.localPort, b.localPort)
                val found = PortScan.open(lo, hi).filter { it == lo || it == hi }
                assertEquals(listOf(lo, hi), found)
            }
        }
    }
}
