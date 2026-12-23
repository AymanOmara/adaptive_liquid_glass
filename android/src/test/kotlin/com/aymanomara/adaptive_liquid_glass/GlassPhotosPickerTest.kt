package com.aymanomara.adaptive_liquid_glass

import android.app.Activity
import android.content.ContextWrapper
import android.content.Intent
import io.flutter.plugin.common.MethodChannel
import org.junit.Assert.assertEquals
import org.junit.Test

class GlassPhotosPickerTest {
    private class Reply : MethodChannel.Result {
        val errors = mutableListOf<String>()
        override fun success(result: Any?) = Unit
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
}
