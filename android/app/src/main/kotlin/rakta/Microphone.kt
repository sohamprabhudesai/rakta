package io.github.sohamprabhudesai.rakta

import android.annotation.SuppressLint
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.SystemClock
import kotlin.concurrent.thread
import kotlin.math.abs

class Microphone(private val level: (Float) -> Unit) {
    @Volatile private var open = true
    @Volatile private var summary = "microphone gave nothing"
    private val asked = SystemClock.elapsedRealtime()
    private val worker = thread(name = "microphone") { listen() }

    fun close(): String {
        open = false
        worker.join(JOIN_MS)
        return summary
    }

    @SuppressLint("MissingPermission")
    private fun listen() {
        var record: AudioRecord? = null
        try {
            val size = maxOf(AudioRecord.getMinBufferSize(RATE, CHANNEL, FORMAT), RATE / 5 * 2)
            record = AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION, RATE, CHANNEL, FORMAT, size)
            record.startRecording()
            val samples = ShortArray(RATE / 50)
            var first = -1L
            var peak = 0
            var total = 0L
            while (open) {
                val count = record.read(samples, 0, samples.size)
                if (count < 0) {
                    summary = "microphone error $count"
                    return
                }
                if (first < 0) first = SystemClock.elapsedRealtime() - asked
                var loudest = 0
                for (i in 0 until count) loudest = maxOf(loudest, abs(samples[i].toInt()))
                peak = maxOf(peak, loudest)
                total += count
                level(minOf(1f, loudest / LOUD))
                val heard = if (peak == 0) "only silence" else "sound, peak $peak"
                summary = "microphone $heard, first after $first ms, ${total * 1000 / RATE} ms long"
            }
        } catch (problem: RuntimeException) {
            summary = "microphone refused: ${problem.javaClass.simpleName}"
        } finally {
            record?.release()
        }
    }

    private companion object {
        const val RATE = 16000
        const val CHANNEL = AudioFormat.CHANNEL_IN_MONO
        const val FORMAT = AudioFormat.ENCODING_PCM_16BIT
        const val LOUD = 9000f
        const val JOIN_MS = 500L
    }
}
