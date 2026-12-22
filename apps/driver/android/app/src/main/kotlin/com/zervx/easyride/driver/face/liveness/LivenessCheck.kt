package com.zervx.easyride.driver.face.liveness

import com.zervx.easyride.driver.face.model.FaceHint
import com.zervx.easyride.driver.face.model.FacePhase
import com.zervx.easyride.driver.face.model.FaceProgress
import com.zervx.easyride.driver.face.model.FaceReading
import kotlin.math.abs

class LivenessCheck(private val guide: FaceGuide) {
    private var phase = FacePhase.ALIGN
    private var phaseStartedAt = 0L
    private var steadySince: Long? = null
    private var lostSince: Long? = null
    private var trackingId: Int? = null
    private var hasActed = false

    fun restart() {
        phase = FacePhase.ALIGN
        steadySince = null
        lostSince = null
        trackingId = null
        hasActed = false
    }

    fun update(faces: List<FaceReading>, brightness: Float, now: Long): FaceProgress {
        val hint = guide.hintFor(faces, brightness)
        if (phase == FacePhase.ALIGN) return align(faces, hint, now)

        val face = faces.singleOrNull()
        val isSamePerson = face != null && face.trackingId == trackingId
        if (!isSamePerson && face != null) return startOver(hint)
        if (face == null || !isAllowedDuringCheck(hint)) {
            val since = lostSince ?: now.also { lostSince = it }
            if (now - since > LOST_GRACE_MS) return startOver(hint)
            return progress(hint, now)
        }
        lostSince = null

        when (phase) {
            FacePhase.COLORS -> if (now - phaseStartedAt >= COLOR_COUNT * COLOR_MS) {
                enter(FacePhase.BLINK, now)
            }
            FacePhase.BLINK -> when {
                FaceGuide.hasClosedEyes(face) -> hasActed = true
                hasActed && hint == FaceHint.HOLD_STILL -> enter(FacePhase.CAPTURE, now)
                !hasActed && now - phaseStartedAt >= BLINK_WAIT_MS -> enter(FacePhase.TURN, now)
            }
            FacePhase.TURN -> when {
                abs(face.yaw) >= TURN_YAW -> hasActed = true
                hasActed && hint == FaceHint.HOLD_STILL -> enter(FacePhase.CAPTURE, now)
            }
            FacePhase.CAPTURE, FacePhase.ALIGN -> Unit
        }
        return progress(hint, now)
    }

    private fun align(faces: List<FaceReading>, hint: FaceHint, now: Long): FaceProgress {
        val id = faces.singleOrNull()?.trackingId
        if (hint != FaceHint.HOLD_STILL || id == null) {
            steadySince = null
            return FaceProgress(FacePhase.ALIGN, hint)
        }
        val since = steadySince?.takeIf { trackingId == id } ?: now
        steadySince = since
        trackingId = id
        val steadyFor = now - since
        if (steadyFor >= STEADY_MS) {
            enter(FacePhase.COLORS, now)
            return progress(hint, now)
        }
        return FaceProgress(FacePhase.ALIGN, hint, fraction = steadyFor.toFloat() / STEADY_MS)
    }

    private fun isAllowedDuringCheck(hint: FaceHint): Boolean = when (hint) {
        FaceHint.HOLD_STILL, FaceHint.OPEN_EYES -> true
        FaceHint.LOOK_STRAIGHT, FaceHint.CENTER_FACE -> phase == FacePhase.TURN
        else -> false
    }

    private fun startOver(hint: FaceHint): FaceProgress {
        restart()
        return FaceProgress(FacePhase.ALIGN, hint)
    }

    private fun enter(next: FacePhase, now: Long) {
        phase = next
        phaseStartedAt = now
        lostSince = null
        hasActed = false
    }

    private fun progress(hint: FaceHint, now: Long): FaceProgress {
        val elapsed = now - phaseStartedAt
        return when (phase) {
            FacePhase.COLORS -> FaceProgress(
                phase,
                hint,
                colorIndex = (elapsed / COLOR_MS).toInt().coerceIn(0, COLOR_COUNT - 1),
                fraction = (elapsed.toFloat() / (COLOR_COUNT * COLOR_MS)).coerceIn(0f, 1f),
            )
            FacePhase.CAPTURE -> FaceProgress(phase, hint, fraction = 1f)
            else -> FaceProgress(phase, hint)
        }
    }

    companion object {
        const val STEADY_MS = 800L
        const val COLOR_COUNT = 4
        const val COLOR_MS = 600L
        const val BLINK_WAIT_MS = 8_000L
        const val LOST_GRACE_MS = 300L
        const val TURN_YAW = 20f
    }
}
