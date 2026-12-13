package com.mileagetechno.hikarikit.tree

import com.mileagetechno.hikarikit.bizcore.HikariKitError
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertThrows
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

/** 階層の個別の確かめ（Python の test_tree.py の API テスト）。 */
class TreeApiTest {
    private fun l(vararg s: String): List<String> = listOf(*s)

    private val t: List<List<String>> = listOf(l("a", ""), l("b", "a"), l("c", "a"), l("d", "b"))

    @Test
    fun 子孫と深さ() {
        assertEquals(l("b", "d", "c"), Tree.descendants(t, "a", false))
        assertEquals(3, Tree.depth(t, "d", 1))
        assertEquals("a", Tree.lowestCommonAncestor(t, "d", "c"))
    }

    @Test
    fun 循環と診断() {
        assertTrue(Tree.hasCycle(listOf(l("a", "b"), l("b", "a"))))
        assertEquals(listOf(l("ORPHAN", "c", "zzz")), Tree.check(listOf(l("a", ""), l("c", "zzz"))))
        assertThrows(HikariKitError::class.java) { Tree.roots(listOf(l("a", "b"), l("b", "a"))) }
    }

    @Test
    fun 深い階層でも落ちない() {
        val n = 50000
        val rows = ArrayList<List<String>>()
        rows.add(l("n0", ""))
        for (i in 1 until n) {
            rows.add(l("n$i", "n" + (i - 1)))
        }
        assertEquals(n - 1, Tree.depth(rows, "n" + (n - 1), 0))
        assertEquals(n, Tree.subtreeSize(rows, "n0"))
        assertEquals(l("n" + (n - 1)), Tree.leaves(rows))
        assertEquals(n - 1, Tree.ancestors(rows, "n" + (n - 1)).size)
        val e = assertThrows(HikariKitError::class.java) { Tree.dfsOrder(rows, 0) }
        assertEquals("!RANGE", e.code())
    }
}
