package com.zervx.easyride.driver.face.liveness

import com.zervx.easyride.driver.face.model.FaceFrame
import com.zervx.easyride.driver.face.model.FaceHint
import com.zervx.easyride.driver.face.model.FaceReading
import kotlin.math.abs

class FaceGuide(private val target: FaceFrame) {
    fun hintFor(faces: List<FaceReading>, brightness: Float): FaceHint {
        val face = faces.singleOrNull()
            ?: return when {
                faces.isNotEmpty() -> FaceHint.MANY_FACES
                brightness < MIN_BRIGHTNESS -> FaceHint.TOO_DARK
                else -> FaceHint.NO_FACE
            }
        val size = face.box.width / target.width
        val offsetX = abs(face.box.centerX - target.centerX) / target.width
        val offsetY = abs(face.box.centerY - target.centerY) / target.height
        return when {
            size > MAX_SIZE -> FaceHint.MOVE_BACK
            offsetX > MAX_OFFSET || offsetY > MAX_OFFSET -> FaceHint.CENTER_FACE
            size < MIN_SIZE -> FaceHint.MOVE_CLOSER
            brightness < MIN_BRIGHTNESS -> FaceHint.TOO_DARK
            !isFacingCamera(face) -> FaceHint.LOOK_STRAIGHT
            !hasOpenEyes(face) -> FaceHint.OPEN_EYES
            else -> FaceHint.HOLD_STILL
        }
    }

    companion object {
        const val MIN_SIZE = 0.62f
        const val MAX_SIZE = 1.02f
        const val MAX_OFFSET = 0.14f
        const val MIN_BRIGHTNESS = 0.16f
        const val MAX_YAW = 12f
        const val MAX_PITCH = 16f
        const val MAX_ROLL = 12f
        const val EYE_OPEN = 0.5f
        const val EYE_CLOSED = 0.25f

        fun isFacingCamera(face: FaceReading): Boolean =
            abs(face.yaw) <= MAX_YAW && abs(face.pitch) <= MAX_PITCH && abs(face.roll) <= MAX_ROLL

        fun hasOpenEyes(face: FaceReading): Boolean =
            (face.leftEyeOpen ?: 0f) >= EYE_OPEN && (face.rightEyeOpen ?: 0f) >= EYE_OPEN

        fun hasClosedEyes(face: FaceReading): Boolean =
            (face.leftEyeOpen ?: 1f) <= EYE_CLOSED && (face.rightEyeOpen ?: 1f) <= EYE_CLOSED
    }
}
