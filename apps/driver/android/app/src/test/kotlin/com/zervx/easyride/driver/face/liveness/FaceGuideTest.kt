package com.zervx.easyride.driver.face.liveness

import com.zervx.easyride.driver.face.model.FaceFrame
import com.zervx.easyride.driver.face.model.FaceHint
import com.zervx.easyride.driver.face.model.FaceReading
import org.junit.Assert.assertEquals
import org.junit.Test

class FaceGuideTest {
    private val guide = FaceGuide(TARGET)

    @Test
    fun `a centered face looking at the camera is asked to hold still`() {
        assertEquals(FaceHint.HOLD_STILL, guide.hintFor(listOf(face()), BRIGHT))
    }

    @Test
    fun `each problem gets its own hint`() {
        val cases = mapOf(
            face(width = 40f) to FaceHint.MOVE_CLOSER,
            face(width = 110f) to FaceHint.MOVE_BACK,
            face(centerX = 130f) to FaceHint.CENTER_FACE,
            face(centerY = 190f) to FaceHint.CENTER_FACE,
            face(yaw = 25f) to FaceHint.LOOK_STRAIGHT,
            face(pitch = -25f) to FaceHint.LOOK_STRAIGHT,
            face(roll = 20f) to FaceHint.LOOK_STRAIGHT,
            face(eyes = 0.1f) to FaceHint.OPEN_EYES,
            face(eyes = null) to FaceHint.OPEN_EYES,
        )
        for ((reading, hint) in cases) {
            assertEquals("$reading", hint, guide.hintFor(listOf(reading), BRIGHT))
        }
    }

    @Test
    fun `nobody, a crowd and the dark are told apart`() {
        assertEquals(FaceHint.NO_FACE, guide.hintFor(emptyList(), BRIGHT))
        assertEquals(FaceHint.TOO_DARK, guide.hintFor(emptyList(), 0.05f))
        assertEquals(FaceHint.TOO_DARK, guide.hintFor(listOf(face()), 0.05f))
        assertEquals(FaceHint.MANY_FACES, guide.hintFor(listOf(face(), face(id = 2)), BRIGHT))
    }

    companion object {
        const val BRIGHT = 0.6f
        val TARGET = FaceFrame(50f, 60f, 150f, 200f)

        fun face(
            width: Float = 80f,
            centerX: Float = 100f,
            centerY: Float = 130f,
            yaw: Float = 0f,
            pitch: Float = 0f,
            roll: Float = 0f,
            eyes: Float? = 0.95f,
            id: Int? = 1,
        ) = FaceReading(
            FaceFrame(centerX - width / 2, centerY - width / 2, centerX + width / 2, centerY + width / 2),
            yaw, pitch, roll, eyes, eyes, id,
        )
    }
}
