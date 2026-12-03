package com.example.camerapack

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.activity.viewModels
import androidx.camera.view.LifecycleCameraController
import androidx.compose.runtime.*
import androidx.compose.ui.platform.LocalContext
import androidx.core.content.ContextCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.compose.collectAsStateWithLifecycle

class CameraActivity : ComponentActivity() {

    private val viewModel: CameraViewModel by viewModels()
    private var hasPermission by mutableStateOf(false)
    private var customPath: String? = null

    private val permissionLauncher =
        registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
            hasPermission = granted
            if (!granted) {
                Toast.makeText(this, "Permission Denied", Toast.LENGTH_SHORT).show()
                setResult(RESULT_CANCELED)
                finish()
            }
        }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        hideSystemUi()

        if (savedInstanceState == null) {
            viewModel.setInitialCamera(intent.getStringExtra("camera_pos") == "front")
        }
        customPath = intent.getStringExtra("custom_path")

        hasPermission = ContextCompat.checkSelfPermission(
            this, Manifest.permission.CAMERA
        ) == PackageManager.PERMISSION_GRANTED
        if (!hasPermission) permissionLauncher.launch(Manifest.permission.CAMERA)

        setContent {
            if (!hasPermission) return@setContent

            val context = LocalContext.current
            val lifecycleOwner = LocalLifecycleOwner.current
            val state by viewModel.state.collectAsStateWithLifecycle()

            val controller = remember {
                LifecycleCameraController(context).apply { bindToLifecycle(lifecycleOwner) }
            }

            LaunchedEffect(Unit) {
                viewModel.events.collect { event ->
                    when (event) {
                        is CameraEvent.PhotoReady -> {
                            setResult(RESULT_OK, Intent().putExtra("capturedphoto", event.path))
                            finish()
                        }
                        is CameraEvent.Error ->
                            Toast.makeText(context, event.message, Toast.LENGTH_SHORT).show()
                    }
                }
            }

            CameraScreen(
                state = state,
                controller = controller,
                onBack = { setResult(RESULT_CANCELED); finish() },
                onCapture = { viewModel.capturePhoto(controller, context, customPath) },
                onFlip = viewModel::flipCamera,
                onFlash = viewModel::toggleFlash,
                onGalleryPicked = { viewModel.onGalleryPicked(context, it) }
            )
        }
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) hideSystemUi()
    }

    private fun hideSystemUi() {
        WindowCompat.setDecorFitsSystemWindows(window, false)
        WindowInsetsControllerCompat(window, window.decorView).apply {
            hide(WindowInsetsCompat.Type.systemBars())
            systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
        }
    }
}