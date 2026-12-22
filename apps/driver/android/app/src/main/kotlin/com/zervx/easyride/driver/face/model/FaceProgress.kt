package com.zervx.easyride.driver.face.model

enum class FacePhase {
    ALIGN,
    COLORS,
    BLINK,
    TURN,
    CAPTURE,
}

enum class FaceHint {
    NO_FACE,
    MANY_FACES,
    TOO_DARK,
    MOVE_CLOSER,
    MOVE_BACK,
    CENTER_FACE,
    LOOK_STRAIGHT,
    OPEN_EYES,
    HOLD_STILL,
}

data class FaceProgress(
    val phase: FacePhase,
    val hint: FaceHint,
    val colorIndex: Int = 0,
    val fraction: Float = 0f,
)
