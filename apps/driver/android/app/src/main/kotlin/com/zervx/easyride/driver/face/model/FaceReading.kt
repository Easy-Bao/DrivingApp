package com.zervx.easyride.driver.face.model

data class FaceReading(
    val box: FaceFrame,
    val yaw: Float,
    val pitch: Float,
    val roll: Float,
    val leftEyeOpen: Float?,
    val rightEyeOpen: Float?,
    val trackingId: Int?,
)
