package local.recorder.callrec

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import javax.xml.parsers.DocumentBuilderFactory

/** The texts of notifications and errors must exist in every language, with the same arguments. */
class StringsTest {
    private fun load(dir: String): Map<String, String> {
        val f = File("src/main/res/$dir/strings.xml")
        assertTrue("$f is missing", f.isFile)
        val nodes = DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(f).getElementsByTagName("string")
        return (0 until nodes.length).associate { nodes.item(it).attributes.getNamedItem("name").nodeValue to nodes.item(it).textContent }
    }

    private fun args(text: String) = Regex("%(\\d+\\$)?[sd]").findAll(text).map { it.value }.toList().sorted()

    private val en = load("values")
    private val others = mapOf("ru" to load("values-ru"), "sr" to load("values-b+sr+Latn"))

    @Test fun `every language has the same texts as English`() {
        for ((lang, m) in others) assertEquals("texts in $lang", en.keys.sorted(), m.keys.sorted())
    }

    @Test fun `no text is empty`() {
        for ((lang, m) in others + ("en" to en)) assertEquals("empty in $lang", emptyList<String>(), m.filter { it.value.isBlank() }.keys.toList())
    }

    @Test fun `every language uses the same arguments as English`() {
        for ((lang, m) in others) for ((k, v) in en) assertEquals("$k in $lang", args(v), args(m[k].orEmpty()))
    }

    @Test fun `Serbian is written in Latin script`() {
        val cyrillic = Regex("[\\u0400-\\u04FF]")
        assertEquals(emptyList<String>(), others.getValue("sr").filter { cyrillic.containsMatchIn(it.value) }.keys.toList())
    }
}
