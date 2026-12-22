package com.zervx.easyride.driver.face.overlay

import android.animation.ArgbEvaluator
import android.animation.ValueAnimator
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.view.View
import android.view.animation.PathInterpolator
import com.zervx.easyride.driver.R

class FaceFrameView(context: Context) : View(context) {
    private val density = resources.displayMetrics.density
    private val ringWidth = 6 * density
    private val colors = ArgbEvaluator()
    private val oval = RectF()
    private val surroundPath = Path()
    private val checkPath = Path()
    private val fill = Paint(Paint.ANTI_ALIAS_FLAG)
    private val stroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }
    private var surround = context.getColor(R.color.face_surface)
    private var ring = context.getColor(R.color.face_outline)
    private var progress = 1f
    private var isDone = false
    private var surroundTarget = surround
    private var ringTarget = ring
    private var animator: ValueAnimator? = null

    init {
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
    }

    fun setTarget(target: RectF) {
        if (oval == target) return
        oval.set(target)
        rebuildPath()
    }

    fun show(surround: Int, ring: Int, progress: Float = 1f, isDone: Boolean = false) {
        val changesColor = surround != surroundTarget || ring != ringTarget
        if (!changesColor && progress == this.progress && isDone == this.isDone) return
        this.progress = progress
        this.isDone = isDone
        if (changesColor) fadeTo(surround, ring)
        invalidate()
    }

    override fun onSizeChanged(width: Int, height: Int, oldWidth: Int, oldHeight: Int) = rebuildPath()

    override fun onDetachedFromWindow() {
        animator?.cancel()
        super.onDetachedFromWindow()
    }

    override fun onDraw(canvas: Canvas) {
        fill.color = surround
        canvas.drawPath(surroundPath, fill)
        stroke.strokeWidth = ringWidth
        if (progress < 1f) {
            stroke.color = context.getColor(R.color.face_outline)
            canvas.drawOval(oval, stroke)
        }
        stroke.color = ring
        canvas.drawArc(oval, -90f, 360f * progress, false, stroke)
        if (isDone) drawCheck(canvas)
    }

    private fun drawCheck(canvas: Canvas) {
        val radius = 24 * density
        val x = oval.centerX()
        val y = oval.bottom
        fill.color = ring
        canvas.drawCircle(x, y, radius, fill)
        checkPath.rewind()
        checkPath.moveTo(x - radius * 0.4f, y + radius * 0.02f)
        checkPath.lineTo(x - radius * 0.1f, y + radius * 0.32f)
        checkPath.lineTo(x + radius * 0.42f, y - radius * 0.28f)
        stroke.color = context.getColor(R.color.face_surface)
        stroke.strokeWidth = 3 * density
        canvas.drawPath(checkPath, stroke)
    }

    private fun rebuildPath() {
        surroundPath.rewind()
        surroundPath.fillType = Path.FillType.EVEN_ODD
        surroundPath.addRect(0f, 0f, width.toFloat(), height.toFloat(), Path.Direction.CW)
        surroundPath.addOval(oval, Path.Direction.CW)
        invalidate()
    }

    private fun fadeTo(nextSurround: Int, nextRing: Int) {
        surroundTarget = nextSurround
        ringTarget = nextRing
        animator?.cancel()
        val fromSurround = surround
        val fromRing = ring
        animator = ValueAnimator.ofFloat(0f, 1f).apply {
            duration = FADE_MS
            interpolator = EASE_OUT
            addUpdateListener {
                surround = colors.evaluate(it.animatedFraction, fromSurround, nextSurround) as Int
                ring = colors.evaluate(it.animatedFraction, fromRing, nextRing) as Int
                invalidate()
            }
            start()
        }
    }

    companion object {
        const val FADE_MS = 220L
        val EASE_OUT = PathInterpolator(0.23f, 1f, 0.32f, 1f)
    }
}
