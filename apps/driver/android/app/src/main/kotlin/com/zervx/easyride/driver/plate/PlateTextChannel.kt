package com.zervx.easyride.driver.plate

import android.content.Context
import android.net.Uri
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException

class PlateTextChannel(private val context: Context) {
    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                READ_LINES -> readLines(call.arguments as? String, result)
                else -> result.notImplemented()
            }
        }
    }

    private fun readLines(path: String?, result: MethodChannel.Result) {
        val photo = try {
            InputImage.fromFilePath(context, Uri.fromFile(File(path.orEmpty())))
        } catch (error: IOException) {
            result.error(UNREADABLE, "The photo could not be opened", error.message)
            return
        }
        val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        recognizer.process(photo)
            .addOnSuccessListener { text ->
                result.success(text.textBlocks.flatMap { it.lines }.map { it.text })
            }
            .addOnFailureListener { error ->
                result.error(UNREADABLE, "The photo could not be read", error.message)
            }
            .addOnCompleteListener { recognizer.close() }
    }

    private companion object {
        const val CHANNEL = "easyride/plate_text"
        const val READ_LINES = "readLines"
        const val UNREADABLE = "unreadable"
    }
}
