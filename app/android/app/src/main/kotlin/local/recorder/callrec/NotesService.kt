package local.recorder.callrec

import android.app.Service
import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.HandlerThread
import android.os.Message
import android.os.Messenger
import android.os.Process
import android.os.SystemClock
import android.util.Log
import com.google.ai.edge.litertlm.Backend
import com.google.ai.edge.litertlm.Content
import com.google.ai.edge.litertlm.ConversationConfig
import com.google.ai.edge.litertlm.Engine
import com.google.ai.edge.litertlm.EngineConfig
import com.google.ai.edge.litertlm.ResponseFormat
import com.google.ai.edge.litertlm.SamplerConfig
import com.google.ai.edge.litertlm.ThinkingConfig

/**
 * Runs the language model for [Notes], in a process of its own (see the manifest).
 *
 * The model takes more memory than the rest of the app many times over. When the phone runs
 * short and ends the process that takes the most, that is this one, and the app that watches over
 * the recording stays. Letting go of the service ends its process, which gives the memory back at once.
 */
class NotesService : Service() {
    private val thread = HandlerThread("callrec-notes").apply { start() }
    private val box by lazy { Messenger(Handler(thread.looper) { answer(it); true }) }
    private var engine: Engine? = null

    override fun onBind(intent: Intent) = box.binder

    override fun onUnbind(intent: Intent): Boolean {
        Process.killProcess(Process.myPid())
        return false
    }

    private fun answer(m: Message) {
        val ask = m.data
        val out = Bundle()
        try {
            val t0 = SystemClock.elapsedRealtime()
            val e = engine ?: Engine(
                EngineConfig(
                    modelPath = ask.getString("model")!!,
                    backend = if (ask.getBoolean("gpu")) Backend.GPU() else Backend.CPU(),
                    maxNumTokens = 6144,
                    cacheDir = cacheDir.absolutePath,
                )
            ).also { it.initialize(); engine = it }
            val t1 = SystemClock.elapsedRealtime()
            val config = ConversationConfig(
                // The likeliest word every time: the same call always gets the same notes.
                samplerConfig = SamplerConfig(topK = 1, topP = 1.0, temperature = 0.0, seed = 1),
                maxOutputToken = 1600,
                thinkingConfig = ThinkingConfig(false),
                enableResponseFormat = true,
            )
            val text = e.createConversation(config).use { talk ->
                talk.sendMessage(ask.getString("prompt")!!, responseFormat = ResponseFormat.json(ask.getString("schema")!!))
                    .contents.contents.filterIsInstance<Content.Text>().joinToString("") { it.text }
            }
            // Sizes and times only: what was said in a call never goes to the log.
            Log.i(TAG, "gpu=${ask.getBoolean("gpu")} load=${t1 - t0} ms, answer=${SystemClock.elapsedRealtime() - t1} ms, ${ask.getString("prompt")!!.length} -> ${text.length} letters")
            out.putString("text", text)
        } catch (t: Throwable) {
            Log.w(TAG, "notes model", t)
            out.putString("error", t.javaClass.simpleName)
        }
        try { m.replyTo?.send(Message.obtain().apply { what = ask.getInt("id"); data = out }) } catch (_: Throwable) { }
    }

    private companion object { const val TAG = "CallRecNotes" }
}
