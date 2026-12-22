package com.zervx.easyride.driver.face.detection

import android.graphics.Bitmap
import android.graphics.Matrix
import android.util.Log
import androidx.camera.core.ImageProxy
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.zervx.easyride.driver.face.liveness.FaceGuide
import com.zervx.easyride.driver.face.model.FaceFrame
import java.io.File

class FacePhotoProcessor(private val directory: File) {
    private val detector = FaceDetectors.photo()

    fun deleteOldPhotos() {
        directory.listFiles { file -> file.name.startsWith(PHOTO_PREFIX) }?.forEach(File::delete)
    }

    fun savePortrait(image: ImageProxy): String? = try {
        image.use(::process)
    } catch (error: Exception) {
        Log.w(LOG_TAG, "Unable to check the captured photo", error)
        null
    }

    fun close() = detector.close()

    private fun process(image: ImageProxy): String? {
        val source = image.toBitmap()
        val rotation = Matrix().apply { postRotate(image.imageInfo.rotationDegrees.toFloat()) }
        val upright = Bitmap.createBitmap(source, 0, 0, source.width, source.height, rotation, true)
        val face = Tasks.await(detector.process(InputImage.fromBitmap(upright, 0))).singleOrNull()
            ?: return null
        val reading = face.toReading(upright.width.toFloat(), upright.height.toFloat())
        if (!FaceGuide.isFacingCamera(reading) || !FaceGuide.hasOpenEyes(reading)) return null
        val box = face.boundingBox
        val area = portraitCrop(
            FaceFrame(box.left.toFloat(), box.top.toFloat(), box.right.toFloat(), box.bottom.toFloat()),
            upright.width,
            upright.height,
        )
        if (area.width < MIN_PHOTO_WIDTH) return null
        val portrait = Bitmap.createBitmap(upright, area.left, area.top, area.width, area.height)
        val file = File.createTempFile(PHOTO_PREFIX, ".jpg", directory)
        file.outputStream().use { portrait.compress(Bitmap.CompressFormat.JPEG, JPEG_QUALITY, it) }
        return file.absolutePath
    }

    private companion object {
        const val LOG_TAG = "EasyRideFacePhoto"
        const val PHOTO_PREFIX = "face_photo_"
        const val JPEG_QUALITY = 92
        const val MIN_PHOTO_WIDTH = 480
    }
}
