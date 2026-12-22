package com.zervx.easyride.driver.face.overlay

import android.content.Context
import android.graphics.RectF
import android.view.View
import android.view.ViewGroup
import androidx.core.view.isVisible
import com.zervx.easyride.driver.face.model.FaceFrame
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

class FaceCaptureLayout(
    context: Context,
    private val preview: View,
    private val frame: FaceFrameView,
    private val close: View,
    private val message: View,
) : ViewGroup(context) {
    private val density = resources.displayMetrics.density
    private val closeSize = (48 * density).roundToInt()
    private val edge = (8 * density).roundToInt()

    init {
        listOf(preview, frame, close, message).forEach(::addView)
        clipToPadding = false
    }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        val width = MeasureSpec.getSize(widthMeasureSpec)
        val height = MeasureSpec.getSize(heightMeasureSpec)
        setMeasuredDimension(width, height)
        val messageWidth = exactly(width - paddingLeft - paddingRight)
        val previewWidth = previewWidth(width, height, messageHeight(messageWidth))
        val previewHeight = (previewWidth / PREVIEW_RATIO).roundToInt()
        preview.measure(exactly(previewWidth), exactly(previewHeight))
        frame.measure(exactly(width), exactly(height))
        close.measure(exactly(closeSize), exactly(closeSize))
        message.measure(
            messageWidth,
            exactly((height - previewTop() - previewHeight - paddingBottom).coerceAtLeast(0)),
        )
    }

    override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
        val previewLeft = (width - preview.measuredWidth) / 2
        val previewTop = previewTop()
        val previewBottom = previewTop + preview.measuredHeight
        preview.layout(previewLeft, previewTop, previewLeft + preview.measuredWidth, previewBottom)
        frame.layout(0, 0, width, height)
        frame.setTarget(
            RectF(
                previewLeft + TARGET.left * preview.measuredWidth,
                previewTop + TARGET.top * preview.measuredHeight,
                previewLeft + TARGET.right * preview.measuredWidth,
                previewTop + TARGET.bottom * preview.measuredHeight,
            ),
        )
        val closeLeft = paddingLeft + edge
        val closeTop = paddingTop + edge
        close.layout(closeLeft, closeTop, closeLeft + closeSize, closeTop + closeSize)
        message.layout(paddingLeft, previewBottom, width - paddingRight, height - paddingBottom)
    }

    private fun previewTop() = paddingTop + edge + closeSize

    private fun messageHeight(widthSpec: Int): Int {
        val textScale = resources.configuration.fontScale
        val titleLines = if (textScale > LARGE_TEXT) 3 else 2
        val text = (titleLines * TITLE_LINE_SP + 2 * NOTE_LINE_SP) * textScale
        val reserved = ((text + MESSAGE_PADDING_DP) * density).roundToInt()
        if (preview.isVisible) return reserved
        message.measure(widthSpec, MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED))
        return max(reserved, message.measuredHeight)
    }

    private fun previewWidth(width: Int, height: Int, messageHeight: Int): Int {
        val room = (height - previewTop() - paddingBottom).toFloat()
        val previewHeight = (room - messageHeight).coerceAtLeast(room * MIN_PREVIEW_SHARE)
        return min((width - paddingLeft - paddingRight).toFloat(), previewHeight * PREVIEW_RATIO)
            .roundToInt()
            .coerceAtLeast(1)
    }

    private fun exactly(size: Int) = MeasureSpec.makeMeasureSpec(size, MeasureSpec.EXACTLY)

    companion object {
        private const val PREVIEW_RATIO = 3f / 4f
        private const val MIN_PREVIEW_SHARE = 0.45f
        private const val LARGE_TEXT = 1.3f
        private const val TITLE_LINE_SP = 27
        private const val NOTE_LINE_SP = 18
        private const val MESSAGE_PADDING_DP = 32
        val TARGET = FaceFrame(0.15f, 0.1f, 0.85f, 0.88f)
    }
}
