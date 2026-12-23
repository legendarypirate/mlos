package com.hbcust.customer

import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import android.widget.Toast
import io.flutter.embedding.android.FlutterFragmentActivity

class MainActivity : FlutterFragmentActivity() {
  private val blockedActionMessage = "Уг үйлдлийг хийх боломжгүй"

  private val screenCaptureCallback by lazy {
    ScreenCaptureCallback {
      Toast.makeText(this, blockedActionMessage, Toast.LENGTH_SHORT).show()
    }
  }

  override fun onCreate(savedInstanceState: Bundle?) {
    // Block screenshots, recent-apps thumbnails, and screen recording of this window.
    window.setFlags(
      WindowManager.LayoutParams.FLAG_SECURE,
      WindowManager.LayoutParams.FLAG_SECURE,
    )
    super.onCreate(savedInstanceState)
  }

  override fun onStart() {
    super.onStart()
    // Android 14+: notify when the user attempts a screenshot of this activity.
    // Requires DETECT_SCREEN_CAPTURE in the manifest (enforced on newer API levels).
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
      try {
        registerScreenCaptureCallback(mainExecutor, screenCaptureCallback)
      } catch (_: SecurityException) {
        // Permission missing on this device/API — FLAG_SECURE still blocks capture.
      }
    }
  }

  override fun onStop() {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
      try {
        unregisterScreenCaptureCallback(screenCaptureCallback)
      } catch (_: IllegalStateException) {
        // Not registered.
      }
    }
    super.onStop()
  }
}
