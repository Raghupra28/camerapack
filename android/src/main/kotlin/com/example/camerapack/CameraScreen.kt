package com.example.camerapack

import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.camera.core.CameraSelector
import androidx.camera.view.LifecycleCameraController
import androidx.camera.view.PreviewView
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView

@Composable
fun CameraScreen(
    state: CameraUiState,
    controller: LifecycleCameraController?,
    onBack: () -> Unit,
    onCapture: () -> Unit,
    onFlip: () -> Unit,
    onFlash: () -> Unit,
    onGalleryPicked: (Uri) -> Unit
) {
    val galleryLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.GetContent()
    ) { uri -> uri?.let(onGalleryPicked) }

    // Sync controller with UI state
    LaunchedEffect(state.isFrontCamera) {
        controller?.cameraSelector =
            if (state.isFrontCamera) CameraSelector.DEFAULT_FRONT_CAMERA
            else CameraSelector.DEFAULT_BACK_CAMERA
    }
    LaunchedEffect(state.isFlashOn, state.isFrontCamera) {
        controller?.enableTorch(state.isFlashOn && !state.isFrontCamera)
    }

    Box(Modifier.fillMaxSize().background(Color.Black)) {

        AndroidView(
            modifier = Modifier.fillMaxSize(),
            factory = { ctx ->
                PreviewView(ctx).apply {
                    scaleType = PreviewView.ScaleType.FILL_CENTER
                    this.controller = controller
                }
            }
        )

        // Top bar
        Row(
            Modifier.fillMaxWidth().statusBarsPadding().padding(16.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            IconButton(onClick = onBack) {
                Icon(Icons.AutoMirrored.Filled.ArrowBack, "Back", tint = Color.White)
            }
            if (!state.isFrontCamera) {
                IconButton(onClick = onFlash) {
                    Icon(
                        if (state.isFlashOn) Icons.Default.FlashOn else Icons.Default.FlashOff,
                        "Flash", tint = Color.White
                    )
                }
            }
        }

        // Bottom controls
        Row(
            Modifier
                .align(Alignment.BottomCenter)
                .fillMaxWidth()
                .navigationBarsPadding()
                .padding(horizontal = 32.dp, vertical = 24.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            IconButton(onClick = { galleryLauncher.launch("image/*") }) {
                Icon(Icons.Default.PhotoLibrary, "Gallery", tint = Color.White)
            }

            Box(
                Modifier
                    .size(72.dp)
                    .border(4.dp, Color.White, CircleShape)
                    .padding(8.dp)
                    .background(if (state.isCapturing) Color.Gray else Color.White, CircleShape)
                    .clickable(enabled = !state.isCapturing, onClick = onCapture)
            )

            IconButton(onClick = onFlip) {
                Icon(Icons.Default.FlipCameraAndroid, "Flip", tint = Color.White)
            }
        }
    }
}