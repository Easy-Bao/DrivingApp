package com.zervx.easyride.driver.face.liveness

import com.zervx.easyride.driver.face.liveness.FaceGuideTest.Companion.BRIGHT
import com.zervx.easyride.driver.face.liveness.FaceGuideTest.Companion.TARGET
import com.zervx.easyride.driver.face.liveness.FaceGuideTest.Companion.face
import com.zervx.easyride.driver.face.model.FacePhase
import com.zervx.easyride.driver.face.model.FaceProgress
import com.zervx.easyride.driver.face.model.FaceReading
import org.junit.Assert.assertEquals
import org.junit.Test

class LivenessCheckTest {
    private val check = LivenessCheck(FaceGuide(TARGET))
    private var now = 0L

    private fun show(durationMs: Long = 0, vararg faces: FaceReading): FaceProgress {
        val end = now + durationMs
        var last = check.update(faces.toList(), BRIGHT, now)
        while (now < end) {
            now += FRAME_MS
            last = check.update(faces.toList(), BRIGHT, now)
        }
        return last
    }

    private fun reachBlink() {
        show(LivenessCheck.STEADY_MS + LivenessCheck.COLOR_COUNT * LivenessCheck.COLOR_MS + 2 * FRAME_MS, face())
        assertEquals(FacePhase.BLINK, show(0, face()).phase)
    }

    @Test
    fun `a steady face goes through every color, a blink and then the photo`() {
        val seen = mutableListOf<Int>()
        assertEquals(FacePhase.ALIGN, show(400, face()).phase)
        while (true) {
            val progress = show(FRAME_MS, face())
            if (progress.phase == FacePhase.BLINK) break
            if (progress.phase == FacePhase.COLORS) seen += progress.colorIndex
        }
        assertEquals(listOf(0, 1, 2, 3), seen.distinct())
        assertEquals(FacePhase.BLINK, show(1_000, face()).phase)
        assertEquals(FacePhase.BLINK, show(80, face(eyes = 0.05f)).phase)
        assertEquals(FacePhase.CAPTURE, show(80, face()).phase)
    }

    @Test
    fun `a still picture that never blinks is never captured`() {
        reachBlink()
        val progress = show(60_000, face())
        assertEquals(FacePhase.TURN, progress.phase)
    }

    @Test
    fun `turning the head works when a blink cannot be seen`() {
        reachBlink()
        show(LivenessCheck.BLINK_WAIT_MS + FRAME_MS, face())
        assertEquals(FacePhase.TURN, show(400, face(yaw = 28f, centerX = 116f)).phase)
        assertEquals(FacePhase.CAPTURE, show(80, face()).phase)
    }

    @Test
    fun `swapping to another person starts over`() {
        reachBlink()
        assertEquals(FacePhase.ALIGN, show(0, face(id = 7)).phase)
    }

    @Test
    fun `a second person or leaving the frame starts over after a moment`() {
        reachBlink()
        assertEquals(FacePhase.BLINK, show(200).phase)
        assertEquals(FacePhase.BLINK, show(0, face()).phase)
        assertEquals(FacePhase.ALIGN, show(500).phase)
        now += 1_000
        reachBlink()
        assertEquals(FacePhase.ALIGN, show(500, face(), face(id = 2)).phase)
    }

    @Test
    fun `moving away while the colors play starts over`() {
        show(1_400, face())
        assertEquals(FacePhase.COLORS, show(0, face()).phase)
        assertEquals(FacePhase.ALIGN, show(500, face(width = 40f)).phase)
    }

    companion object {
        const val FRAME_MS = 40L
    }
}
