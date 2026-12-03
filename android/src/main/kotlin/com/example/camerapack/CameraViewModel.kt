package com.example.camerapack

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.net.Uri
import androidx.camera.core.ImageCapture
import androidx.camera.core.ImageCaptureException
import androidx.camera.view.LifecycleCameraController
import androidx.core.content.ContextCompat
import androidx.exifinterface.media.ExifInterface
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.receiveAsFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File
import java.io.FileOutputStream

data class CameraUiState(
    val isFrontCamera: Boolean = false,
    val isFlashOn: Boolean = false,
    val isCapturing: Boolean = false
)

sealed interface CameraEvent {
    data class PhotoReady(val path: String) : CameraEvent
    data class Error(val message: String) : CameraEvent
}

class CameraViewModel : ViewModel() {

    private val _state = MutableStateFlow(CameraUiState())
    val state: StateFlow<CameraUiState> = _state.asStateFlow()

    // One-shot events (result / errors)
    private val _events = Channel<CameraEvent>(Channel.BUFFERED)
    val events = _events.receiveAsFlow()

    fun setInitialCamera(front: Boolean) {
        _state.update { it.copy(isFrontCamera = front) }
    }

    fun flipCamera() {
        _state.update { it.copy(isFrontCamera = !it.isFrontCamera, isFlashOn = false) }
    }

    fun toggleFlash() {
        _state.update { if (it.isFrontCamera) it else it.copy(isFlashOn = !it.isFlashOn) }
    }

    fun capturePhoto(
        controller: LifecycleCameraController,
        context: Context,
        customPath: String?
    ) {
        if (_state.value.isCapturing) return
        _state.update { it.copy(isCapturing = true) }

        val appContext = context.applicationContext
        val isFront = _state.value.isFrontCamera
        val photoFile = customPath?.let { File(it) }
            ?: File(appContext.externalCacheDir ?: appContext.cacheDir, "${System.currentTimeMillis()}.jpg")

        val options = ImageCapture.OutputFileOptions.Builder(photoFile).build()

        controller.takePicture(
            options,
            ContextCompat.getMainExecutor(appContext),
            object : ImageCapture.OnImageSavedCallback {
                override fun onImageSaved(result: ImageCapture.OutputFileResults) {
                    viewModelScope.launch {
                        val path = withContext(Dispatchers.IO) {
                            runCatching { fixImage(photoFile, isFront) }.getOrNull()
                        }
                        _state.update { it.copy(isCapturing = false) }
                        if (path != null) _events.send(CameraEvent.PhotoReady(path))
                        else _events.send(CameraEvent.Error("Failed to process image"))
                    }
                }

                override fun onError(exc: ImageCaptureException) {
                    _state.update { it.copy(isCapturing = false) }
                    _events.trySend(CameraEvent.Error("Capture failed: ${exc.message}"))
                }
            }
        )
    }

    fun onGalleryPicked(context: Context, uri: Uri) {
        viewModelScope.launch {
            val path = withContext(Dispatchers.IO) {
                runCatching {
                    val file = File.createTempFile(
                        "gallery_${System.currentTimeMillis()}", ".jpg", context.cacheDir
                    )
                    context.contentResolver.openInputStream(uri)?.use { input ->
                        file.outputStream().use { input.copyTo(it) }
                    }
                    file.absolutePath
                }.getOrNull()
            }
            if (path != null) _events.send(CameraEvent.PhotoReady(path))
            else _events.send(CameraEvent.Error("Unable to read selected image"))
        }
    }

    /** Applies EXIF rotation and mirrors once for the front camera. Returns the file path. */
    private fun fixImage(file: File, isFront: Boolean): String {
        val path = file.absolutePath
        val bitmap = BitmapFactory.decodeFile(path) ?: error("decode failed")

        val orientation = ExifInterface(path).getAttributeInt(
            ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL
        )

        val matrix = Matrix()
        when (orientation) {
            ExifInterface.ORIENTATION_ROTATE_90 -> matrix.postRotate(90f)
            ExifInterface.ORIENTATION_ROTATE_180 -> matrix.postRotate(180f)
            ExifInterface.ORIENTATION_ROTATE_270 -> matrix.postRotate(270f)
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> matrix.postScale(-1f, 1f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> matrix.postScale(1f, -1f)
            ExifInterface.ORIENTATION_TRANSPOSE -> { matrix.postRotate(90f); matrix.postScale(-1f, 1f) }
            ExifInterface.ORIENTATION_TRANSVERSE -> { matrix.postRotate(270f); matrix.postScale(-1f, 1f) }
        }
        if (isFront) matrix.postScale(-1f, 1f) // match mirrored preview

        val fixed = Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
        FileOutputStream(path).use { fixed.compress(Bitmap.CompressFormat.JPEG, 100, it) }
        bitmap.recycle()
        fixed.recycle()
        return path
    }
}