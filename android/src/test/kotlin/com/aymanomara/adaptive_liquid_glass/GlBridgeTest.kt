package com.aymanomara.adaptive_liquid_glass

import android.graphics.SurfaceTexture
import android.view.Surface
import org.junit.Assert.assertEquals
import org.junit.Assert.fail
import org.junit.Test

class GlBridgeTest {
    @Test
    fun aFailedSetupReleasesTheEncoderSurface() {
        var released = 0
        val surface = object : Surface(SurfaceTexture(0)) {
            override fun release() {
                released++
            }
        }
        // The stubbed EGL of a unit test has no display, so setup fails.
        try {
            GlBridge(surface)
            fail("expected setup to fail")
        } catch (e: Exception) {
            assertEquals(1, released)
        }
    }

    @Test
    fun teardownRunsNewestFirstPastAFailingStepAndOnlyOnce() {
        val ran = mutableListOf<Int>()
        val teardown = Teardown()
        teardown.add { ran += 1 }
        teardown.add { throw IllegalStateException("already gone") }
        teardown.add { ran += 3 }
        teardown.run()
        teardown.run()
        assertEquals(listOf(3, 1), ran)
    }
}
