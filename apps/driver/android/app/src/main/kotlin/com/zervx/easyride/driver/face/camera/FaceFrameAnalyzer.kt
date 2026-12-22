package com.zervx.easyride.driver.face.camera

import android.graphics.Matrix
import android.util.Size
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.mlkit.vision.MlKitAnalyzer
import androidx.camera.view.CameraController
import com.google.mlkit.vision.face.Face
import com.zervx.easyride.driver.face.detection.FaceDetectors
import java.util.concurrent.Executor

class FaceFrameAnalyzer(
    resultExecutor: Executor,
    onFaces: (faces: List<Face>, brightness: Float) -> Unit,
) : ImageAnalysis.Analyzer {
    private val detector = FaceDetectors.live()

    @Volatile
    private var brightness = 1f
    private val faces = MlKitAnalyzer(
        listOf(detector),
        CameraController.COORDINATE_SYSTEM_VIEW_REFERENCED,
        resultExecutor,
    ) { result -> onFaces(result.getValue(detector).orEmpty(), brightness) }

    override fun analyze(image: ImageProxy) {
        brightness = centerBrightness(image)
        faces.analyze(image)
    }

    override fun getDefaultTargetResolution(): Size = faces.defaultTargetResolution

    override fun getTargetCoordinateSystem(): Int = faces.targetCoordinateSystem

    override fun updateTransform(matrix: Matrix?) = faces.updateTransform(matrix)

    fun close() = detector.close()

    private fun centerBrightness(image: ImageProxy): Float {
        val plane = image.planes[0]
        val buffer = plane.buffer
        var total = 0L
        var count = 0
        for (y in image.height / 4 until image.height * 3 / 4 step SAMPLE_STEP) {
            for (x in image.width / 4 until image.width * 3 / 4 step SAMPLE_STEP) {
                total += buffer.get(y * plane.rowStride + x * plane.pixelStride).toInt() and 0xFF
                count++
            }
        }
        return if (count == 0) 1f else total / (count * 255f)
    }

    private companion object {
        const val SAMPLE_STEP = 8
    }
}
