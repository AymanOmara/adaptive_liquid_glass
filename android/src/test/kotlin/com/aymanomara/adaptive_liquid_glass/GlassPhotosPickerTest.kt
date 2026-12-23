package com.aymanomara.adaptive_liquid_glass

import android.app.Activity
import android.content.ContextWrapper
import android.content.Intent
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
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

    @Test
    fun disposeStopsTheImportThread() {
        val io = Executors.newSingleThreadExecutor()
        GlassPhotosPicker(ContextWrapper(null), io).dispose()
        assertTrue(io.isShutdown)
    }
}
