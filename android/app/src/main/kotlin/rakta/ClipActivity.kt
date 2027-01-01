package io.github.sohamprabhudesai.rakta

import android.app.Activity
import android.os.Bundle
import java.io.File
import kotlin.concurrent.thread
import org.bloodlang.ui.BloodView

class ClipActivity : Activity() {
    private lateinit var view: BloodView

    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        System.loadLibrary("rakta")
        view = BloodView(this)
        view.id = R.id.blood
        setContentView(view)
        thread(name = "speech") {
            val reply = Speech.hear(unpack().toByteArray()) ?: return@thread
            runOnUiThread { show(reply) }
        }
    }

    private fun show(reply: ByteArray) {
        if (isDestroyed || view.postEvent(HEARD, reply)) return
        view.postDelayed({ show(reply) }, RETRY_MS)
    }

    private fun unpack(): String {
        for (name in listOf("en-ru-uk.tzf", "silero_vad.onnx", "jfk.wav")) {
            val file = File(filesDir, name)
            val size = assets.openFd(name).use { it.length }
            if (file.length() == size) continue
            assets.open(name).use { from -> file.outputStream().use { from.copyTo(it) } }
        }
        return filesDir.path
    }

    private companion object {
        const val HEARD = 1
        const val RETRY_MS = 50L
    }
}
