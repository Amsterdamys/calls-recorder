package local.recorder.callrec

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class NotesTextTest {
    private fun JSONObject.strings(k: String) = getJSONArray(k).let { a -> (0 until a.length()).map { a.getString(it) } }

    @Test fun `the language of a call is told apart`() {
        assertEquals("Russian", NotesText.language("Добрый день, вы оставляли заявку на ремонт ванной."))
        assertEquals("Serbian, in Latin script", NotesText.language("Dobar dan, zovem da potvrdimo vaš termin kod doktora, sutra u deset."))
        assertEquals("Serbian, in Latin script", NotesText.language("Halo. E ćao, jesi li kod kuće? Majstor dolazi oko pet, dao sam mu tvoj broj."))
        assertEquals("English", NotesText.language("Hello, I'm calling to confirm your appointment. Yes, I will be there, okay."))
        assertNull(NotesText.language("Guten Tag, hier spricht Frau Müller vom Finanzamt Hamburg."))
        assertNull(NotesText.language("123 ..."))
    }

    @Test fun `a long call is cut between lines and nothing is lost`() {
        val lines = (1..200).map { "Line number $it of a long call." }
        val parts = NotesText.parts(lines, 500)
        assertTrue(parts.size > 5)
        assertTrue(parts.all { it.length <= 500 })
        assertEquals(lines, parts.flatMap { it.split("\n") })
        assertEquals(1, NotesText.parts(listOf("short"), 500).size)
    }

    @Test fun `a few words are not worth notes`() {
        assertTrue(NotesText.tooShort(listOf("Hello?", "Hello? Wrong number, sorry.")))
        assertFalse(NotesText.tooShort(listOf("Hi, it is Marko.", "Can you bring the invoice on Friday, they want it signed.")))
    }

    @Test fun `the answer becomes notes, and rubbish does not`() {
        val n = NotesText.parse("""Here: {"topic":"Car repair.","summary":"S","facts":["180 euros"," ","180 euros"],"todo":["Call back"],"questions":[{"question":"Timing belt?","reply":"I would have to ask","answered":false},{"question":"How much?","reply":"180","answered":true}]}""")!!
        assertEquals("Car repair", n.getString("topic"))
        assertEquals(listOf("180 euros"), n.strings("facts"))
        assertEquals(listOf("Timing belt?"), n.strings("open"))
        assertNull(NotesText.parse("I cannot help with that."))
        assertNull(NotesText.parse("""{"topic":"","summary":"S"}"""))
        assertNull(NotesText.parse("""{"topic":"cut off","sum"""))
    }

    @Test fun `no to-do tells the user to hand out a code`() {
        for (t in listOf(
            "Provide the code from the SMS.", "Give the bank your PIN", "Tell them the password", "Сообщить код из СМС", "Назвать пароль банку",
            "Poslati kod iz SMS poruke", "Dati lozinku službi banke", "Reći šifru",
        )) assertTrue(t, NotesText.givesSecret(t))
        for (t in listOf(
            "Call the bank.", "Bring the insurance card", "Send the new version by Friday", "Сообщить Виктору, что калитка зелёная, код 4417",
            "Сообщить классному руководителю до четверга", "Прислать смету на почту", "Ostaviti paket kod komšije", "Poslati nalaze kod doktora Ilića",
            "Ponesiti ličnu kartu", "Возьмите паспорт",
        )) assertFalse(t, NotesText.givesSecret(t))
        val n = NotesText.parse("""{"topic":"Bank","todo":["Call the bank.","Provide the code from the SMS."]}""")!!
        assertEquals(listOf("Call the bank."), n.strings("todo"))
    }

    @Test fun `the parts of a long call are put together`() {
        fun part(t: String, vararg facts: String) = JSONObject().put("topic", t).put("summary", t).put("facts", JSONArray(facts.toList())).put("todo", JSONArray(listOf("a"))).put("open", JSONArray())
        val m = NotesText.merge(listOf(part("one", "x", "y"), part("two", "y", "z")))
        assertEquals("one", m.getString("topic"))
        assertEquals(listOf("x", "y", "z"), m.strings("facts"))
        assertEquals(1, m.getJSONArray("todo").length())
    }

    @Test fun `what is asked holds the call and its language, and both schemas are JSON`() {
        val p = NotesText.prompt("Dobar dan, da li je stan slobodan? Jeste.")
        assertTrue(p.contains("Serbian")); assertTrue(p.endsWith("Jeste."))
        assertEquals(5, JSONObject(NotesText.SCHEMA).getJSONArray("required").length())
        assertEquals(2, JSONObject(NotesText.JOIN_SCHEMA).getJSONArray("required").length())
    }
}
