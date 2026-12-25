package local.recorder.callrec

import android.app.LocaleManager
import android.content.Context
import android.content.res.Configuration
import android.content.res.Resources
import android.os.Build
import android.os.LocaleList
import java.util.Locale

/**
 * The language of the app: the one chosen in Settings, otherwise the phone's, otherwise English.
 * The screens (Flutter) ask this side which one it is, see app/lib/lang.dart.
 */
object Lang {
    val ALL = listOf("en", "sr", "ru")

    /**
     * [pref] is the choice made in the app ("" for none), [system] the phone's languages as
     * codes, in the user's order. Without a choice it is the first of them that the app has:
     * English first and Russian second gives English, German first and Russian second Russian.
     */
    fun pick(pref: String, system: List<String>): String =
        if (pref in ALL) pref else system.firstOrNull { it in ALL } ?: "en"

    /** Serbian is shown in Latin script, whichever script the phone itself uses. */
    fun locale(lang: String): Locale = Locale.forLanguageTag(if (lang == "sr") "sr-Latn" else lang)

    fun pref(c: Context): String = Prefs.sp(c).getString("lang", "").orEmpty()

    /**
     * The phone's languages in the user's own order. Not taken from the app's resources: there
     * Android has moved a language the app is translated into to the front, so a phone set to
     * English first and Russian second would report Russian. A language set for this app alone
     * in the phone's settings comes first.
     */
    private fun phoneLanguages(c: Context): List<String> {
        var list: LocaleList? = null
        try {
            if (Build.VERSION.SDK_INT >= 33) {
                val lm = c.getSystemService(LocaleManager::class.java)
                list = lm?.applicationLocales?.takeIf { !it.isEmpty } ?: lm?.systemLocales
            }
        } catch (_: Throwable) { }
        if (list == null || list.isEmpty) list = Resources.getSystem().configuration.locales
        return (0 until list.size()).map { list[it].language }
    }

    /** The language to show. The screens ask for it, so both sides always agree. */
    fun current(c: Context): String = pick(pref(c), phoneLanguages(c))

    @Volatile private var cached: Pair<String, Context>? = null

    /** A context whose texts are in the app's language. */
    fun ctx(c: Context): Context {
        val lang = current(c)
        cached?.let { if (it.first == lang) return it.second }
        val conf = Configuration(c.applicationContext.resources.configuration)
        conf.setLocale(locale(lang))
        return c.applicationContext.createConfigurationContext(conf).also { cached = lang to it }
    }
}

/** A text in the app's language. */
fun Context.t(id: Int, vararg args: Any): String = Lang.ctx(this).getString(id, *args)
