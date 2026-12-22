package com.zervx.easyride.driver.face.camera

import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.util.Size
import androidx.activity.ComponentActivity
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageCapture
import androidx.camera.core.ImageCaptureException
import androidx.camera.core.ImageProxy
import androidx.camera.core.resolutionselector.ResolutionSelector
import androidx.camera.core.resolutionselector.ResolutionStrategy
import androidx.camera.view.CameraController
import androidx.camera.view.LifecycleCameraController
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import com.google.mlkit.vision.face.Face
import com.zervx.easyride.driver.face.detection.FacePhotoProcessor
import com.zervx.easyride.driver.face.detection.toReading
import com.zervx.easyride.driver.face.liveness.FaceGuide
import com.zervx.easyride.driver.face.liveness.LivenessCheck
import com.zervx.easyride.driver.face.model.FaceFrame
import com.zervx.easyride.driver.face.model.FacePhase
import com.zervx.easyride.driver.face.model.FaceProgress
import java.io.File
import java.util.concurrent.Executors

interface FaceCameraListener {
    fun onProgress(progress: FaceProgress)

    fun onPhoto(path: String)

    fun onRetry()

    fun onUnavailable()
}

class FaceCameraController(
    private val activity: ComponentActivity,
    private val previewView: PreviewView,
    target: FaceFrame,
    private val listener: FaceCameraListener,
) {
    private val mainHandler = Handler(Looper.getMainLooper())
    private val mainExecutor = ContextCompat.getMainExecutor(activity)
    private val analysisWorker = Executors.newSingleThreadExecutor()
    private val photoWorker = Executors.newSingleThreadExecutor()
    private val check = LivenessCheck(FaceGuide(target))
    private val camera = LifecycleCameraController(activity)
    private val analyzer = FaceFrameAnalyzer(mainExecutor, ::onFaces)
    private val photos = FacePhotoProcessor(activity.cacheDir)
    private var isCapturing = false
    private var isClosed = false

    fun start() {
        photoWorker.execute(photos::deleteOldPhotos)
        camera.setEnabledUseCases(CameraController.IMAGE_CAPTURE or CameraController.IMAGE_ANALYSIS)
        camera.imageAnalysisBackpressureStrategy = ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST
        camera.imageCaptureResolutionSelector = ResolutionSelector.Builder()
            .setResolutionStrategy(
                ResolutionStrategy(
                    PHOTO_SIZE,
                    ResolutionStrategy.FALLBACK_RULE_CLOSEST_HIGHER_THEN_LOWER,
                ),
            )
            .build()
        camera.setImageAnalysisAnalyzer(analysisWorker, analyzer)
        camera.initializationFuture.addListener({ if (!isClosed) bindFrontCamera() }, mainExecutor)
        previewView.controller = camera
    }

    fun close() {
        isClosed = true
        camera.clearImageAnalysisAnalyzer()
        camera.unbind()
        analysisWorker.execute(analyzer::close)
        photoWorker.execute(photos::close)
        analysisWorker.shutdown()
        photoWorker.shutdown()
    }

    private fun bindFrontCamera() {
        try {
            if (camera.hasCamera(CameraSelector.DEFAULT_FRONT_CAMERA)) {
                camera.cameraSelector = CameraSelector.DEFAULT_FRONT_CAMERA
                camera.bindToLifecycle(activity)
                return
            }
        } catch (error: RuntimeException) {
            Log.w(LOG_TAG, "Unable to start the front camera", error)
        }
        listener.onUnavailable()
    }

    private fun onFaces(faces: List<Face>, brightness: Float) {
        val width = previewView.width.toFloat()
        val height = previewView.height.toFloat()
        if (isClosed || isCapturing || width <= 0f || height <= 0f) return
        val progress = check.update(
            faces.map { it.toReading(width, height) },
            brightness,
            SystemClock.elapsedRealtime(),
        )
        listener.onProgress(progress)
        if (progress.phase == FacePhase.CAPTURE) capture()
    }

    private fun capture() {
        isCapturing = true
        camera.takePicture(
            photoWorker,
            object : ImageCapture.OnImageCapturedCallback() {
                override fun onCaptureSuccess(image: ImageProxy) {
                    val path = photos.savePortrait(image)
                    mainHandler.post { finish(path) }
                }

                override fun onError(exception: ImageCaptureException) {
                    Log.w(LOG_TAG, "Unable to take the photo", exception)
                    mainHandler.post { finish(null) }
                }
            },
        )
    }

    private fun finish(path: String?) {
        when {
            isClosed -> path?.let { File(it).delete() }
            path == null -> {
                check.restart()
                isCapturing = false
                listener.onRetry()
            }
            else -> {
                camera.clearImageAnalysisAnalyzer()
                listener.onPhoto(path)
            }
        }
    }

    private companion object {
        const val LOG_TAG = "EasyRideFaceCamera"
        val PHOTO_SIZE = Size(1920, 1440)
    }
}
