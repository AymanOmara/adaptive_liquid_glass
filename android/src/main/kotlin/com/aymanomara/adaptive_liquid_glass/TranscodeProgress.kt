package com.aymanomara.adaptive_liquid_glass

import java.util.concurrent.TimeUnit
import java.util.concurrent.TimeoutException

/**
 * Measures inactivity rather than total duration, so long videos can
 * finish. Shared between the codec thread (which advances it) and the
 * supervisor (which reads [stalled]). [openTimeoutNanos] applies until the
 * first [advanced], for a source that answers slowly and then flows.
 */
internal class TranscodeProgress(
    private val timeoutNanos: Long = TimeUnit.SECONDS.toNanos(30),
    private val openTimeoutNanos: Long = timeoutNanos,
    private val now: () -> Long = System::nanoTime,
    private val cancel: ImportCancel? = null,
    private val onAdvance: ((Long) -> Unit)? = null,
) {
    init {
        require(timeoutNanos > 0 && openTimeoutNanos > 0)
    }

    @Volatile
    private var lastProgress = now()

    @Volatile
    private var started = false

    /** Set by the supervisor when it gives up on this call. */
    @Volatile
    var abandoned = false

    /** [presentationTimeUs] of the frame just handled, or -1. */
    fun advanced(presentationTimeUs: Long = -1) {
        // An abandoned call that unwedges stops here instead of running on.
        if (abandoned) throw java.util.concurrent.CancellationException("Codec call abandoned.")
        lastProgress = now()
        started = true
        if (presentationTimeUs >= 0) onAdvance?.invoke(presentationTimeUs)
    }

    fun stalled(): Boolean =
        now() - lastProgress >= if (started) timeoutNanos else openTimeoutNanos

    fun checkActive() {
        if (abandoned) throw java.util.concurrent.CancellationException("Codec call abandoned.")
        cancel?.check()
        if (stalled()) throw TimeoutException("Video codec stopped making progress.")
    }
}
