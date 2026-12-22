package com.zervx.easyride.driver.face.bridge

import android.app.Activity
import android.content.Intent
import com.zervx.easyride.driver.face.FaceCaptureActivity
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

class FaceCaptureChannel(private val activity: Activity) {
    private var pendingPhoto: MethodChannel.Result? = null

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == TAKE_PHOTO) takePhoto(result) else result.notImplemented()
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != REQUEST_CODE) return
        val path = data?.getStringExtra(FaceCaptureActivity.EXTRA_PATH)
        pendingPhoto?.success(path.takeIf { resultCode == Activity.RESULT_OK })
        pendingPhoto = null
    }

    private fun takePhoto(result: MethodChannel.Result) {
        if (pendingPhoto != null) {
            result.error("busy", "The face camera is already open", null)
            return
        }
        pendingPhoto = result
        activity.startActivityForResult(Intent(activity, FaceCaptureActivity::class.java), REQUEST_CODE)
    }

    private companion object {
        const val CHANNEL = "easyride/face_capture"
        const val TAKE_PHOTO = "takePhoto"
        const val REQUEST_CODE = 4109
    }
}
