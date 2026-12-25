package local.recorder.callrec

import org.junit.Assert.assertEquals
import org.junit.Test

class LangTest {
    @Test fun `with no choice made, a Russian phone gets Russian`() = assertEquals("ru", Lang.pick("", listOf("ru")))
    @Test fun `with no choice made, a Serbian phone gets Serbian`() = assertEquals("sr", Lang.pick("", listOf("sr")))
    @Test fun `with no choice made, an English phone gets English`() = assertEquals("en", Lang.pick("", listOf("en")))
    @Test fun `a phone in any other language gets English`() = assertEquals("en", Lang.pick("", listOf("de")))
    @Test fun `a phone with no language reported gets English`() = assertEquals("en", Lang.pick("", emptyList()))
    // The Honor this was found on: English (Serbia) first, Russian second.
    @Test fun `English first and Russian second gives English`() = assertEquals("en", Lang.pick("", listOf("en", "ru")))
    @Test fun `a first language the app does not have is skipped for the second one`() = assertEquals("ru", Lang.pick("", listOf("de", "ru")))
    @Test fun `a language chosen in the app wins over the phone`() = assertEquals("ru", Lang.pick("ru", listOf("sr")))
    @Test fun `English chosen in the app wins over a Russian phone`() = assertEquals("en", Lang.pick("en", listOf("ru")))
    @Test fun `a choice the app does not know falls back to the phone`() = assertEquals("sr", Lang.pick("xx", listOf("sr")))

    @Test fun `Serbian is shown in Latin script`() = assertEquals("sr-Latn", Lang.locale("sr").toLanguageTag())
    @Test fun `Russian maps to its own locale`() = assertEquals("ru", Lang.locale("ru").toLanguageTag())
    @Test fun `English maps to its own locale`() = assertEquals("en", Lang.locale("en").toLanguageTag())
}
