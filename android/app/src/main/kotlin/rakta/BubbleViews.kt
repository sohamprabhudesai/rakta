package io.github.sohamprabhudesai.rakta

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Typeface
import android.view.View

@SuppressLint("ViewConstructor")
class BubbleView(context: Context) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        textAlign = Paint.Align.CENTER
        typeface = Typeface.DEFAULT_BOLD
    }
    var listening = false
        set(value) {
            field = value
            invalidate()
        }

    init {
        contentDescription = "Hold to speak"
    }

    override fun onDraw(canvas: Canvas) {
        val middle = width / 2f
        paint.color = context.getColor(if (listening) R.color.red_bright else R.color.overlay_line)
        canvas.drawCircle(middle, middle, middle, paint)
        paint.color = context.getColor(R.color.overlay)
        canvas.drawCircle(middle, middle, middle * 0.94f, paint)
        paint.color = context.getColor(R.color.red)
        canvas.drawCircle(middle, middle, middle * 0.76f, paint)
        paint.color = context.getColor(R.color.text)
        paint.textSize = width * 0.46f
        canvas.drawText("र", middle, middle + width * 0.15f, paint)
    }
}

class LineView(context: Context) : View(context) {
    private val levels = FloatArray(80)
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val shape = Path()

    fun push(level: Float) {
        levels.copyInto(levels, 1, 0, levels.size - 1)
        levels[0] = level
        postInvalidateOnAnimation()
    }

    override fun onDraw(canvas: Canvas) {
        val unit = resources.displayMetrics.density
        val middle = height / 2f
        val step = (width - 8 * unit) / (levels.size - 1)
        shape.rewind()
        for (i in levels.indices) {
            val x = 4 * unit + i * step
            val y = middle - (4 + 11 * levels[i]) * unit
            if (i == 0) shape.moveTo(x, y) else shape.lineTo(x, y)
        }
        for (i in levels.indices.reversed()) shape.lineTo(4 * unit + i * step, middle + (4 + 11 * levels[i]) * unit)
        shape.close()
        paint.style = Paint.Style.FILL
        paint.color = context.getColor(R.color.red)
        canvas.drawPath(shape, paint)
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = 1.3f * unit
        paint.color = context.getColor(R.color.red_bright)
        canvas.drawPath(shape, paint)
    }
}
