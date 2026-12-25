package local.recorder.callrec

import android.content.Context
import android.os.Build
import io.github.muntashirakon.adb.AbsAdbConnectionManager
import org.bouncycastle.asn1.x500.X500Name
import org.bouncycastle.cert.jcajce.JcaX509CertificateConverter
import org.bouncycastle.cert.jcajce.JcaX509v3CertificateBuilder
import org.bouncycastle.operator.jcajce.JcaContentSignerBuilder
import java.io.ByteArrayInputStream
import java.io.File
import java.math.BigInteger
import java.security.KeyFactory
import java.security.KeyPairGenerator
import java.security.PrivateKey
import java.security.cert.Certificate
import java.security.cert.CertificateFactory
import java.security.spec.PKCS8EncodedKeySpec
import java.util.Date
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.TimeoutException

/**
 * The app's own ADB client. It talks to the ADB daemon of this same phone through Wireless
 * debugging, which is how the app gets to run the recording helper with shell rights.
 * The key pair is what the phone remembers after pairing, so it is created once and kept.
 */
class Adb private constructor(c: Context) : AbsAdbConnectionManager() {
    private val key: PrivateKey
    private val cert: Certificate

    init {
        setApi(Build.VERSION.SDK_INT)
        setTimeout(10, TimeUnit.SECONDS)
        val keyFile = File(c.filesDir, "adb_key.p8")
        val certFile = File(c.filesDir, "adb_cert.der")
        var k: PrivateKey? = null
        var x: Certificate? = null
        if (keyFile.exists() && certFile.exists()) {
            try {
                k = KeyFactory.getInstance("RSA").generatePrivate(PKCS8EncodedKeySpec(keyFile.readBytes()))
                x = CertificateFactory.getInstance("X.509").generateCertificate(ByteArrayInputStream(certFile.readBytes()))
            } catch (_: Throwable) {
                k = null; x = null
            }
        }
        if (k == null || x == null) {
            val pair = KeyPairGenerator.getInstance("RSA").apply { initialize(2048) }.generateKeyPair()
            val name = X500Name("CN=Call Recorder")
            val now = System.currentTimeMillis()
            val holder = JcaX509v3CertificateBuilder(
                name, BigInteger.valueOf(now), Date(now - 86_400_000L), Date(now + 30L * 365 * 86_400_000L), name, pair.public
            ).build(JcaContentSignerBuilder("SHA256withRSA").build(pair.private))
            k = pair.private
            x = JcaX509CertificateConverter().getCertificate(holder)
            keyFile.writeBytes(k.encoded)
            certFile.writeBytes(x.encoded)
        }
        key = k!!
        cert = x!!
    }

    override fun getPrivateKey(): PrivateKey = key
    override fun getCertificate(): Certificate = cert
    override fun getDeviceName(): String = "CallRecorder"

    /**
     * Runs a shell command and returns what it printed. The command must print [done] as its
     * last word: a command that leaves a background process behind does not always close
     * the stream, so the end of the output cannot be relied on.
     */
    fun shell(command: String, done: String, timeoutMs: Long): String {
        val stream = openStream("shell:$command")
        val reader = Executors.newSingleThreadExecutor()
        val sb = StringBuffer()
        try {
            val out = reader.submit {
                val buf = ByteArray(4096)
                val inp = stream.openInputStream()
                while (!sb.contains(done)) {
                    val n = try { inp.read(buf) } catch (_: Throwable) { -1 }
                    if (n < 0) break
                    sb.append(String(buf, 0, n, Charsets.UTF_8))
                }
            }
            try {
                out.get(timeoutMs, TimeUnit.MILLISECONDS)
            } catch (_: TimeoutException) {
                throw java.io.IOException("The phone did not answer in time. " + sb.toString().trim().takeLast(200))
            }
            return sb.toString()
        } finally {
            try { stream.close() } catch (_: Throwable) { }
            reader.shutdownNow()
        }
    }

    companion object {
        @Volatile private var instance: Adb? = null

        fun get(c: Context): Adb = instance ?: synchronized(this) {
            instance ?: Adb(c.applicationContext).also { instance = it }
        }
    }
}
