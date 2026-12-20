package ru.wishka.memory.server

import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * schema.sql режется на команды без базы: «;» в комментарии не должна
 * ломать команду (так в CI все проверки на PostgreSQL падали с
 * «too many clients»: схема не ложилась, пулы соединений оставались открытыми).
 */
class SchemaTest {
    private val sql = PgStore::class.java.getResource("/schema.sql")!!.readText()

    @Test
    fun everyStatementIsCommand() {
        val list = PgStore.statements(sql)
        assertTrue(list.size > 20)
        val starts = setOf("CREATE", "ALTER", "INSERT", "UPDATE", "DROP", "DO")
        list.forEach { st ->
            val first = st.substringBefore(' ').substringBefore('\n').uppercase()
            assertTrue("Не команда: ${st.take(80)}", first in starts)
            assertTrue("Комментарий внутри команды: ${st.take(80)}", st.lines().none { it.trimStart().startsWith("--") })
        }
    }

    @Test
    fun semicolonInCommentIsHarmless() {
        val list = PgStore.statements("-- первое; второе\nCREATE TABLE a (x INT);\n-- ещё; и ещё\nCREATE TABLE b (y INT);")
        assertTrue(list == listOf("CREATE TABLE a (x INT)", "CREATE TABLE b (y INT)"))
    }
}
