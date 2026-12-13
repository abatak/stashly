package com.antoniobatak.stashly

import android.net.Uri
import android.os.Handler
import android.os.Looper
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.label.ImageLabeler
import com.google.mlkit.vision.label.ImageLabeling
import com.google.mlkit.vision.label.defaults.ImageLabelerOptions
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    // Created on first use; the model ships with the app.
    private var labeler: ImageLabeler? = null

    // Decoding a full camera photo takes long enough to drop frames, so it
    // runs off the main thread; results go back on the main thread.
    private val decoder: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainThread = Handler(Looper.getMainLooper())

    private fun labeler(): ImageLabeler = labeler ?: ImageLabeling.getClient(
        ImageLabelerOptions.Builder().setConfidenceThreshold(0.6f).build()
    ).also { labeler = it }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "stashly/photo_labels")
            .setMethodCallHandler { call, result ->
                if (call.method != "label") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val path = call.argument<String>("path")
                if (path == null) {
                    result.success(emptyList<Any>())
                    return@setMethodCallHandler
                }
                // Suggestions are optional: any problem just means none.
                decoder.execute {
                    val image = try {
                        InputImage.fromFilePath(this, Uri.fromFile(File(path)))
                    } catch (e: Exception) {
                        null
                    }
                    mainThread.post {
                        if (image == null) {
                            result.success(emptyList<Any>())
                            return@post
                        }
                        labeler().process(image)
                            .addOnSuccessListener { labels ->
                                result.success(labels.map {
                                    mapOf(
                                        "label" to it.text,
                                        "confidence" to it.confidence.toDouble(),
                                    )
                                })
                            }
                            .addOnFailureListener { result.success(emptyList<Any>()) }
                    }
                }
            }
    }

    override fun onDestroy() {
        decoder.shutdown()
        labeler?.close()
        labeler = null
        super.onDestroy()
    }
}
