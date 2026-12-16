package app.readcon.reader

import android.view.MotionEvent
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var stylusButtonChannel: MethodChannel? = null
    private var stylusButtonPressed = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        stylusButtonChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "app.readcon.reader/stylus_button",
        )
    }

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        dispatchStylusButtonState(event)
        return super.dispatchTouchEvent(event)
    }

    override fun dispatchGenericMotionEvent(event: MotionEvent): Boolean {
        dispatchStylusButtonState(event)
        return super.dispatchGenericMotionEvent(event)
    }

    private fun dispatchStylusButtonState(event: MotionEvent) {
        if (event.pointerCount == 0) return
        val index = event.actionIndex.coerceIn(0, event.pointerCount - 1)
        val toolType = event.getToolType(index)
        if (toolType != MotionEvent.TOOL_TYPE_STYLUS &&
            toolType != MotionEvent.TOOL_TYPE_ERASER
        ) return

        val buttonMask = MotionEvent.BUTTON_STYLUS_PRIMARY or
            MotionEvent.BUTTON_STYLUS_SECONDARY or
            MotionEvent.BUTTON_SECONDARY
        val pressed = event.buttonState and buttonMask != 0
        if (pressed == stylusButtonPressed) return

        stylusButtonPressed = pressed
        stylusButtonChannel?.invokeMethod("stylusButtonChanged", pressed)
    }
}
