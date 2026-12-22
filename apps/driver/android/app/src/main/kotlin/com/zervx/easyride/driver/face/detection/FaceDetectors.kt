package com.zervx.easyride.driver.face.detection

import com.google.mlkit.vision.face.Face
import com.google.mlkit.vision.face.FaceDetection
import com.google.mlkit.vision.face.FaceDetector
import com.google.mlkit.vision.face.FaceDetectorOptions
import com.zervx.easyride.driver.face.model.FaceFrame
import com.zervx.easyride.driver.face.model.FaceReading

object FaceDetectors {
    private const val MIN_FACE_SIZE = 0.15f

    fun live(): FaceDetector = FaceDetection.getClient(options().enableTracking().build())

    fun photo(): FaceDetector = FaceDetection.getClient(options().build())

    private fun options() = FaceDetectorOptions.Builder()
        .setPerformanceMode(FaceDetectorOptions.PERFORMANCE_MODE_FAST)
        .setLandmarkMode(FaceDetectorOptions.LANDMARK_MODE_ALL)
        .setClassificationMode(FaceDetectorOptions.CLASSIFICATION_MODE_ALL)
        .setMinFaceSize(MIN_FACE_SIZE)
}

fun Face.toReading(width: Float, height: Float) = FaceReading(
    box = FaceFrame(
        boundingBox.left / width,
        boundingBox.top / height,
        boundingBox.right / width,
        boundingBox.bottom / height,
    ),
    yaw = headEulerAngleY,
    pitch = headEulerAngleX,
    roll = headEulerAngleZ,
    leftEyeOpen = leftEyeOpenProbability,
    rightEyeOpen = rightEyeOpenProbability,
    trackingId = trackingId,
)
