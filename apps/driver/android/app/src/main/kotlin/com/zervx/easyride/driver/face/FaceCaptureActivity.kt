package com.zervx.easyride.driver.face

import android.Manifest
import android.animation.ValueAnimator
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Typeface
import android.net.Uri
import android.os.Bundle
import android.os.SystemClock
import android.provider.Settings
import android.view.Gravity
import android.view.HapticFeedbackConstants
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.ImageButton
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.activity.ComponentActivity
import androidx.activity.result.contract.ActivityResultContracts
import androidx.camera.view.PreviewView
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.isVisible
import com.zervx.easyride.driver.R
import com.zervx.easyride.driver.face.camera.FaceCameraController
import com.zervx.easyride.driver.face.camera.FaceCameraListener
import com.zervx.easyride.driver.face.model.FaceHint
import com.zervx.easyride.driver.face.model.FacePhase
import com.zervx.easyride.driver.face.model.FaceProgress
import com.zervx.easyride.driver.face.overlay.FaceCaptureLayout
import com.zervx.easyride.driver.face.overlay.FaceFrameView
import io.flutter.FlutterInjector

class FaceCaptureActivity : ComponentActivity(), FaceCameraListener {
    private lateinit var preview: PreviewView
    private lateinit var frame: FaceFrameView
    private lateinit var title: TextView
    private lateinit var note: TextView
    private lateinit var action: Button
    private var camera: FaceCameraController? = null
    private var isBlocked = false
    private var isFinished = false
    private var shownTitle = 0
    private var shownAt = 0L
    private var shownPhase = FacePhase.ALIGN

    private val cameraPermission =
        registerForActivityResult(ActivityResultContracts.RequestPermission()) { isGranted ->
            if (isGranted) startCamera() else showPermissionNeeded()
        }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE or WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        window.attributes = window.attributes.apply {
            screenBrightness = WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_FULL
        }
        WindowCompat.setDecorFitsSystemWindows(window, false)
        setContentView(buildContent())
        if (hasCameraPermission()) {
            startCamera()
        } else if (savedInstanceState == null) {
            showIdle(R.string.face_permission_title, R.string.face_permission_note)
            cameraPermission.launch(Manifest.permission.CAMERA)
        } else {
            showPermissionNeeded()
        }
    }

    override fun onResume() {
        super.onResume()
        if (isBlocked && hasCameraPermission()) startCamera()
    }

    override fun onDestroy() {
        camera?.close()
        super.onDestroy()
    }

    override fun onProgress(progress: FaceProgress) {
        if (isFinished) return
        val now = SystemClock.elapsedRealtime()
        val nextTitle = titleFor(progress)
        val isNewPhase = progress.phase != shownPhase
        if (nextTitle != shownTitle) {
            if (!isNewPhase && now - shownAt < HINT_HOLD_MS) return
            setTitle(nextTitle, now)
        }
        if (isNewPhase) {
            if (progress.phase == FacePhase.BLINK) note.setText(R.string.face_note)
            shownPhase = progress.phase
            frame.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
        }
        val isColorStep = progress.phase == FacePhase.COLORS
        val stepColor = getColor(CHECK_COLORS[progress.colorIndex % CHECK_COLORS.size])
        val fillsScreen = isColorStep && ValueAnimator.areAnimatorsEnabled()
        frame.show(
            surround = if (fillsScreen) stepColor else getColor(R.color.face_surface),
            ring = when {
                fillsScreen -> getColor(R.color.face_surface)
                isColorStep -> stepColor
                else -> getColor(ringFor(progress))
            },
            progress = if (progress.phase == FacePhase.ALIGN && progress.hint == FaceHint.HOLD_STILL) {
                progress.fraction
            } else {
                1f
            },
        )
        note.setTextColor(getColor(if (fillsScreen) R.color.face_ink else R.color.face_muted))
    }

    override fun onPhoto(path: String) {
        isFinished = true
        setTitle(R.string.face_done, SystemClock.elapsedRealtime())
        frame.show(getColor(R.color.face_surface), getColor(R.color.face_success), isDone = true)
        frame.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        setResult(RESULT_OK, Intent().putExtra(EXTRA_PATH, path))
        frame.postDelayed(::finish, DONE_HOLD_MS)
    }

    override fun onRetry() {
        note.setText(R.string.face_retry_note)
        frame.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
    }

    override fun onUnavailable() = showIdle(R.string.face_unavailable_title, R.string.face_unavailable_note)

    private fun startCamera() {
        if (camera != null) return
        isBlocked = false
        action.isVisible = false
        note.setText(R.string.face_note)
        setTitle(R.string.face_none, SystemClock.elapsedRealtime())
        preview.isVisible = true
        camera = FaceCameraController(this, preview, FaceCaptureLayout.TARGET, this).also(FaceCameraController::start)
    }

    private fun showPermissionNeeded() {
        isBlocked = !shouldShowRequestPermissionRationale(Manifest.permission.CAMERA)
        showIdle(
            R.string.face_permission_title,
            if (isBlocked) R.string.face_blocked_note else R.string.face_permission_note,
        )
        action.setText(if (isBlocked) R.string.face_open_settings else R.string.face_allow)
        action.isVisible = true
    }

    private fun showIdle(titleId: Int, noteId: Int) {
        preview.isVisible = false
        note.setText(noteId)
        note.setTextColor(getColor(R.color.face_muted))
        setTitle(titleId, SystemClock.elapsedRealtime())
        frame.show(getColor(R.color.face_surface), getColor(R.color.face_outline))
    }

    private fun onAction() {
        if (isBlocked) {
            startActivity(
                Intent(
                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    Uri.fromParts("package", packageName, null),
                ),
            )
        } else {
            cameraPermission.launch(Manifest.permission.CAMERA)
        }
    }

    private fun hasCameraPermission() =
        checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED

    private fun setTitle(titleId: Int, now: Long) {
        shownTitle = titleId
        shownAt = now
        title.setText(titleId)
        title.animate().cancel()
        title.alpha = 0.4f
        title.animate().alpha(1f).setDuration(TITLE_FADE_MS).setInterpolator(FaceFrameView.EASE_OUT)
    }

    private fun titleFor(progress: FaceProgress): Int = when (progress.phase) {
        FacePhase.COLORS -> R.string.face_colors
        FacePhase.BLINK -> R.string.face_blink
        FacePhase.TURN -> R.string.face_turn
        FacePhase.ALIGN, FacePhase.CAPTURE -> when (progress.hint) {
            FaceHint.NO_FACE -> R.string.face_none
            FaceHint.MANY_FACES -> R.string.face_many
            FaceHint.TOO_DARK -> R.string.face_dark
            FaceHint.MOVE_CLOSER -> R.string.face_closer
            FaceHint.MOVE_BACK -> R.string.face_back
            FaceHint.CENTER_FACE -> R.string.face_center
            FaceHint.LOOK_STRAIGHT -> R.string.face_straight
            FaceHint.OPEN_EYES -> R.string.face_eyes
            FaceHint.HOLD_STILL -> R.string.face_hold
        }
    }

    private fun ringFor(progress: FaceProgress): Int = when (progress.phase) {
        FacePhase.BLINK, FacePhase.TURN -> R.color.face_ink
        FacePhase.CAPTURE, FacePhase.COLORS -> R.color.face_success
        FacePhase.ALIGN -> when (progress.hint) {
            FaceHint.NO_FACE -> R.color.face_outline
            FaceHint.HOLD_STILL -> R.color.face_success
            else -> R.color.face_adjust
        }
    }

    private fun buildContent(): View {
        val bold = brandFont("Product_Sans_Bold.ttf")
        val regular = brandFont("Product_Sans_Regular.ttf")
        preview = PreviewView(this).apply {
            implementationMode = PreviewView.ImplementationMode.PERFORMANCE
            scaleType = PreviewView.ScaleType.FILL_CENTER
            importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
        }
        frame = FaceFrameView(this)
        val close = ImageButton(this).apply {
            setImageResource(R.drawable.ic_face_close)
            background = null
            contentDescription = getString(R.string.face_close)
            setOnClickListener { finish() }
        }
        title = TextView(this).apply {
            typeface = bold
            textSize = 22f
            gravity = Gravity.CENTER
            setTextColor(getColor(R.color.face_ink))
            accessibilityLiveRegion = View.ACCESSIBILITY_LIVE_REGION_POLITE
        }
        note = TextView(this).apply {
            typeface = regular
            textSize = 14f
            gravity = Gravity.CENTER
            setTextColor(getColor(R.color.face_muted))
            setPadding(0, dp(8), 0, 0)
            accessibilityLiveRegion = View.ACCESSIBILITY_LIVE_REGION_POLITE
        }
        action = Button(this).apply {
            typeface = bold
            textSize = 16f
            isAllCaps = false
            stateListAnimator = null
            setTextColor(getColor(R.color.face_surface))
            setBackgroundResource(R.drawable.face_button)
            isVisible = false
            setOnClickListener { onAction() }
        }
        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(24), dp(8), dp(24), dp(16))
            addView(title)
            addView(note)
            addView(
                action,
                LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(52)).apply {
                    topMargin = dp(20)
                },
            )
        }
        val message = ScrollView(this).apply {
            isFillViewport = true
            addView(column)
        }
        return FaceCaptureLayout(this, preview, frame, close, message).apply {
            setBackgroundColor(getColor(R.color.face_placeholder))
            ViewCompat.setOnApplyWindowInsetsListener(this) { view, insets ->
                val bars = insets.getInsets(
                    WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout(),
                )
                view.setPadding(bars.left, bars.top, bars.right, bars.bottom)
                WindowInsetsCompat.CONSUMED
            }
        }
    }

    private fun brandFont(name: String): Typeface = try {
        val key = FlutterInjector.instance().flutterLoader()
            .getLookupKeyForAsset("assets/fonts/$name", "design_system")
        Typeface.createFromAsset(assets, key)
    } catch (_: RuntimeException) {
        Typeface.DEFAULT
    }

    private fun dp(value: Int) = (value * resources.displayMetrics.density).toInt()

    companion object {
        const val EXTRA_PATH = "path"
        private const val HINT_HOLD_MS = 350L
        private const val DONE_HOLD_MS = 900L
        private const val TITLE_FADE_MS = 160L
        private val CHECK_COLORS = intArrayOf(
            R.color.face_check_blue,
            R.color.face_check_green,
            R.color.face_check_amber,
            R.color.face_check_pink,
        )
    }
}
