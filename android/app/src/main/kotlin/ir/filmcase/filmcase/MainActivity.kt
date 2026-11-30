package ir.filmcase.filmcase

import android.app.UiModeManager
import android.content.Context
import android.content.res.Configuration
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun getDartEntrypointArgs(): List<String> {
        val mode = getSystemService(Context.UI_MODE_SERVICE) as UiModeManager
        return if (mode.currentModeType == Configuration.UI_MODE_TYPE_TELEVISION) listOf("--tv") else emptyList()
    }
}
