package local.recorder.callrec

import android.app.ActivityManager
import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/**
 * The language model that reads a transcript and writes the notes of the call.
 *
 * Google Gemma 4 E2B in the form made for Android phones. Of the three small models tried on
 * calls in English, Serbian and Russian it found the most, above all the questions that
 * were left open, and it made up no numbers.
 */
object NotesModel : DownloadedModel(
    "gemma-4-e2b", "Google Gemma 4 E2B", "notes",
    "https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm/resolve/c6a1202a829ddd234650c1adaebfa7215c935c8b/",
    listOf(Part("gemma-4-E2B-it.litertlm", 2481831936, "3bbd6af6e175fec302cf1a0ebbbf13a0dd15a446215e20abec980042d9f27415")),
) {
    fun file(c: Context) = java.io.File(dir(c), "gemma-4-E2B-it.litertlm")

    /** The model takes up to 1.7 GB of memory while it works: not for a phone with less than 6 GB. */
    fun fits(c: Context): Boolean {
        val m = ActivityManager.MemoryInfo()
        c.getSystemService(ActivityManager::class.java).getMemoryInfo(m)
        return m.totalMem >= 5_300_000_000L
    }

    override fun onDone(c: Context) = Notes.kick(c, now = true)
}

/** What is asked of the model, and what becomes of its answer. No Android in here: it is all tested. */
object NotesText {
    /** A transcript longer than this is read in parts. The model takes about 6000 tokens at a time. */
    const val PART = 9000

    private const val ME = "Me: "
    private const val OTHER = "Other: "

    /** The lines of a transcript with who says them, where that is known; what one person says in a row is one line. */
    fun lines(said: List<Pair<Int, String>>): List<String> {
        if (said.none { it.first != 0 }) return said.map { it.second }
        val out = ArrayList<String>()
        var last = 0
        for ((who, text) in said) {
            if (who == last && out.isNotEmpty() && out.last().length < 600) out[out.size - 1] = out.last() + " " + text
            else out += (if (who == Line.ME) ME else OTHER) + text
            last = who
        }
        return out
    }

    /** The parts of a long transcript, cut between lines. */
    fun parts(lines: List<String>, max: Int = PART): List<String> {
        val out = ArrayList<String>()
        val part = StringBuilder()
        for (l in lines) {
            if (part.isNotEmpty() && part.length + l.length + 1 > max) { out += part.toString(); part.setLength(0) }
            if (part.isNotEmpty()) part.append('\n')
            part.append(l.take(max))
        }
        if (part.isNotEmpty()) out += part.toString()
        return out
    }

    /** Too little was said for notes: a wrong number, a voicemail greeting cut short. */
    fun tooShort(lines: List<String>) = lines.sumOf { l -> l.removePrefix(ME).removePrefix(OTHER).split(' ').count { it.isNotBlank() } } < 12

    private val english = setOf("the", "is", "you", "to", "and", "it", "i'm", "i", "a", "of", "that", "for", "yes", "okay", "what", "can", "will")
    private val serbian = setOf("da", "je", "se", "ne", "na", "sam", "što", "šta", "dobro", "hvala", "to", "li", "za", "ja", "ti", "nije", "ću", "može", "su", "kod")

    /** The language of the call, by name, as the model has to be told it. Null when it is none of the three. */
    fun language(text: String): String? {
        val letters = text.count { it.isLetter() }
        if (letters == 0) return null
        if (text.count { it in 'А'..'я' || it == 'ё' || it == 'Ё' } * 2 > letters) return "Russian"
        val words = text.lowercase().split(Regex("[^\\p{L}']+")).filter { it.isNotEmpty() }
        val en = words.count { it in english }
        val sr = words.count { it in serbian } + words.count { w -> w.any { it in "čćšžđ" } }
        return when {
            maxOf(en, sr) * 12 < words.size -> null
            sr > en -> "Serbian, in Latin script"
            else -> "English"
        }
    }

    fun prompt(transcript: String): String {
        val sides = transcript.lineSequence().all { it.startsWith(ME) || it.startsWith(OTHER) }
        val speakers = if (sides) "Each line begins with who says it: Me is the owner of this phone, Other is the other person. The transcript"
        else "The transcript has no speaker names and"
        val lang = language(transcript.replace(Regex("(?m)^(Me|Other): "), ""))?.let { "Write every value in $it." } ?: "Write every value in the language of the call."
        return """You write short notes about one phone call from its automatic transcript. $speakers can contain misheard words. $lang
Use only what was said, in plain, correct sentences. Never guess. Keep numbers, times, dates, prices, codes and addresses in the words of the call.
- topic: what the call was about, at most 8 words.
- summary: one or two sentences.
- facts: the concrete details worth keeping: times, dates, prices, codes, addresses, names, decisions. One per entry.
- todo: everything that somebody still has to do after the call. Go through the call from start to end and collect every promise ("I'll pay on Monday", "we'll call you back"), every request that was agreed to ("bring your card", "buy bread") and every errand. One action per entry, with its time if one was said. Never list something a person refused to do. Name a person only if the call names them.
- questions: the questions about the matter of the call, each with the reply it got, in the words of the call. answered is false when the reply was like "I don't know", "I have to ask", "let me think" or "somebody else will tell you", or when there was no reply. answered is true when the reply was yes, no or a fact.
Answer with JSON.

Transcript:
$transcript"""
    }

    /** For a long call: one topic and one summary out of those of its parts. */
    fun joinPrompt(summaries: List<String>): String {
        val all = summaries.joinToString("\n")
        val lang = language(all)?.let { "Write in $it." } ?: "Write in the language of the text."
        return """These are summaries of the parts of one phone call, in order. $lang Use only what they say.
- topic: what the whole call was about, at most 8 words.
- summary: two or three sentences about the whole call.
Answer with JSON.

$all"""
    }

    private fun str(max: Int) = JSONObject().put("type", "string").put("maxLength", max)
    private fun list(n: Int) = JSONObject().put("type", "array").put("items", str(160)).put("maxItems", n)
    private fun schema(vararg p: Pair<String, JSONObject>) = JSONObject().put("type", "object")
        .put("properties", JSONObject().also { o -> p.forEach { (k, v) -> o.put(k, v) } })
        .put("required", JSONArray(p.map { it.first })).put("additionalProperties", false).toString()

    /** Every question with its reply, so that the model has to look at the reply before it calls a question open. */
    private val QUESTIONS get() = JSONObject().put("type", "array").put("maxItems", 6).put(
        "items",
        JSONObject(schema("question" to str(160), "reply" to str(120), "answered" to JSONObject().put("type", "boolean"))),
    )

    val SCHEMA: String get() = schema("topic" to str(80), "summary" to str(400), "facts" to list(8), "todo" to list(6), "questions" to QUESTIONS)
    val JOIN_SCHEMA: String get() = schema("topic" to str(80), "summary" to str(500))

    private fun strings(a: JSONArray?): List<String> =
        (0 until (a?.length() ?: 0)).mapNotNull { a!!.opt(it) as? String }.map { it.trim() }.filter { it.isNotEmpty() }

    /** The model's answer as notes, or null when it is not one. Text around the JSON is passed over. */
    fun parse(answer: String): JSONObject? {
        val from = answer.indexOf('{'); val to = answer.lastIndexOf('}')
        if (from < 0 || to <= from) return null
        val o = try { JSONObject(answer.substring(from, to + 1)) } catch (_: Throwable) { return null }
        val topic = o.optString("topic").trim().trimEnd('.')
        if (topic.isEmpty()) return null
        return JSONObject().put("topic", topic).put("summary", o.optString("summary").trim())
            .put("facts", JSONArray(strings(o.optJSONArray("facts")).distinct()))
            .put("todo", JSONArray(strings(o.optJSONArray("todo")).filter { !givesSecret(it) }.distinct()))
            .put("open", JSONArray(unanswered(o.optJSONArray("questions"))))
    }

    // Word borders are spelled out: what "\b" takes for a letter differs between Java and Android.
    private val secret = Regex("""(?<!\p{L})(((code|passcode|pin|password|cvv|cvc|card number|sms|код|пин|смс)(?!\p{L}))|парол|кода(?!\p{L})|номер карты|lozink|šifr|broj kartice|kod (iz|sa)(?!\p{L}))""", RegexOption.IGNORE_CASE)
    private val giving = Regex("""(?<!\p{L})(((provide|give|send|tell|share|read|say|enter|confirm|дать|дай|dati|daj|reci|reći)(?!\p{L}))|сообщ|назва|назов|продикт|отправ|переда|предостав|скаж|сказа|pošalj|posla|kaž|dostav|pruž|saopšt|navedi|navest)""", RegexOption.IGNORE_CASE)

    /**
     * A to-do that tells the user to hand out a code or a password. In a call from a swindler
     * the model writes one even when the user refused, and forbidding it in the instructions did not
     * help. A to-do that names the code itself ("tell Viktor the gate code is 4417") is an errand and stays.
     */
    fun givesSecret(todo: String) = secret.containsMatchIn(todo) && giving.containsMatchIn(todo) && !Regex("""\d{3}""").containsMatchIn(todo)

    private fun unanswered(a: JSONArray?): List<String> = (0 until (a?.length() ?: 0)).mapNotNull { a!!.optJSONObject(it) }
        .filter { !it.optBoolean("answered", true) }.map { it.optString("question").trim() }.filter { it.isNotEmpty() }.distinct()

    /** The lists of all parts one after another; topic and summary are the first part's until they are joined. */
    fun merge(parts: List<JSONObject>): JSONObject {
        val out = JSONObject(parts.first().toString())
        for (k in listOf("facts", "todo", "open")) out.put(k, JSONArray(parts.flatMap { strings(it.optJSONArray(k)) }.distinct()))
        return out
    }
}
