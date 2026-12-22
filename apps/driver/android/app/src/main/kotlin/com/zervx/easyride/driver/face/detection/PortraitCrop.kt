package com.zervx.easyride.driver.face.detection

import com.zervx.easyride.driver.face.model.FaceFrame
import kotlin.math.min
import kotlin.math.roundToInt

data class CropArea(val left: Int, val top: Int, val width: Int, val height: Int)

fun portraitCrop(face: FaceFrame, imageWidth: Int, imageHeight: Int): CropArea {
    val scale = min(
        1f,
        min(imageWidth / (face.width * WIDTH_IN_FACES), imageHeight / (face.width * WIDTH_IN_FACES * HEIGHT_RATIO)),
    )
    val width = (face.width * WIDTH_IN_FACES * scale).roundToInt().coerceIn(1, imageWidth)
    val height = (width * HEIGHT_RATIO).roundToInt().coerceIn(1, imageHeight)
    return CropArea(
        left = (face.centerX - width / 2f).roundToInt().coerceIn(0, imageWidth - width),
        top = (face.centerY - height / 2f).roundToInt().coerceIn(0, imageHeight - height),
        width = width,
        height = height,
    )
}

private const val WIDTH_IN_FACES = 2f
private const val HEIGHT_RATIO = 1.25f
