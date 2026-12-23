package com.aymanomara.adaptive_liquid_glass

import android.app.Activity
import android.content.ContextWrapper
import android.content.Intent
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.AbstractExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class GlassPhotosPickerTest {
    private class Reply : MethodChannel.Result {
        val errors = mutableListOf<String>()
        val values = mutableListOf<Any?>()
        override fun success(result: Any?) {
            values += result
        }
        override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
            errors += errorCode
        }
        override fun notImplemented() = Unit
    }

    @Test
    fun aPickerThatMayNotBeStartedFailsThatPickOnly() {
        val picker = GlassPhotosPicker(ContextWrapper(null))
        picker.activity = object : Activity() {
            override fun startActivityForResult(intent: Intent, requestCode: Int) =
                throw SecurityException("Permission denial")
        }
        val first = Reply()
        val second = Reply()
        picker.pick(1, "images", GlassPhotosPicker.Options(), first)
        picker.pick(1, "images", GlassPhotosPicker.Options(), second)
        assertEquals(listOf("no_picker"), first.errors)
        assertEquals(listOf("no_picker"), second.errors)
    }

    private class Host(private val finishing: Boolean) : Activity() {
        override fun startActivityForResult(intent: Intent, requestCode: Int) = Unit
        override fun isFinishing() = finishing
    }

    @Test
    fun aFinishedActivityEndsTheSelectionItCanNoLongerReceive() {
        val picker = GlassPhotosPicker(ContextWrapper(null))
        picker.activity = Host(finishing = true)
        val first = Reply()
        picker.pick(1, "images", GlassPhotosPicker.Options(), first)
        picker.detach()
        picker.detach()
        assertEquals(
            listOf(mapOf("items" to emptyList<Any>(), "dropped" to 0, "cancelled" to false)),
            first.values,
        )
        picker.activity = Host(finishing = false)
        val second = Reply()
        picker.pick(1, "images", GlassPhotosPicker.Options(), second)
        assertEquals(emptyList<String>(), second.errors)
    }

    @Test
    fun aRecreatedActivityKeepsTheSelectionPending() {
        val picker = GlassPhotosPicker(ContextWrapper(null))
        picker.activity = Host(finishing = false)
        val first = Reply()
        picker.pick(1, "images", GlassPhotosPicker.Options(), first)
        picker.detach()
        picker.activity = Host(finishing = false)
        val second = Reply()
        picker.pick(1, "images", GlassPhotosPicker.Options(), second)
        assertEquals(emptyList<Any?>(), first.values)
        assertEquals(listOf("already_active"), second.errors)
    }

    /** Keeps the import task so the test can run it. */
    private class Held : AbstractExecutorService() {
        val tasks = mutableListOf<Runnable>()
        override fun execute(command: Runnable) {
            tasks += command
        }
        override fun shutdown() = Unit
        override fun shutdownNow(): List<Runnable> = emptyList()
        override fun isShutdown() = false
        override fun isTerminated() = false
        override fun awaitTermination(timeout: Long, unit: TimeUnit) = true
    }

    @Test
    fun anErrorDuringAnImportDoesNotEscapeItsThread() {
        val context = object : ContextWrapper(null) {
            override fun getCacheDir(): File = throw OutOfMemoryError("no room")
        }
        val io = Held()
        val picker = GlassPhotosPicker(context, io)
        picker.activity = Host(finishing = false)
        picker.pick(1, "images", GlassPhotosPicker.Options(), Reply())
        picker.onActivityResult(GlassPhotosPicker.REQUEST_CODE, Activity.RESULT_OK, Intent())
        io.tasks.single().run() // an Error here would end the app
    }

    @Test
    fun aResizedSideNeverRoundsToNothing() {
        assertEquals(100 to 1, GlassPhotosPicker.resizedSides(10_000, 20, 0.01))
        assertEquals(1 to 1, GlassPhotosPicker.resizedSides(3, 2, 0.001))
        assertEquals(1000 to 750, GlassPhotosPicker.resizedSides(4000, 3000, 0.25))
    }

    @Test
    fun disposeAnswersAnOpenSelectionOnce() {
        val picker = GlassPhotosPicker(ContextWrapper(null))
        picker.activity = Host(finishing = false)
        val reply = Reply()
        picker.pick(1, "images", GlassPhotosPicker.Options(), reply)
        picker.dispose()
        picker.dispose()
        picker.onActivityResult(GlassPhotosPicker.REQUEST_CODE, Activity.RESULT_CANCELED, null)
        assertEquals(
            listOf(mapOf("items" to emptyList<Any>(), "dropped" to 0, "cancelled" to false)),
            reply.values,
        )
    }

    @Test
    fun disposeStopsTheImportThread() {
        val io = Executors.newSingleThreadExecutor()
        GlassPhotosPicker(ContextWrapper(null), io).dispose()
        assertTrue(io.isShutdown)
    }
}
