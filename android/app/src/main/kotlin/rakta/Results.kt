package io.github.sohamprabhudesai.rakta

import android.content.Context
import java.io.File
import java.time.LocalTime
import java.time.temporal.ChronoUnit

object Results {
    private const val NAME = "trial.txt"

    fun file(context: Context) = File(context.filesDir, NAME)

    @Synchronized
    fun add(context: Context, line: String) {
        file(context).appendText("${LocalTime.now().truncatedTo(ChronoUnit.SECONDS)} $line\n")
    }

    @Synchronized
    fun read(context: Context): List<String> = file(context).takeIf { it.exists() }?.readLines() ?: emptyList()
}
