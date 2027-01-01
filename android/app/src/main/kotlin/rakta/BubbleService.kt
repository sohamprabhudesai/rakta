package io.github.sohamprabhudesai.rakta

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.InputMethod
import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.pm.ServiceInfo
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Handler
import android.os.HandlerThread
import android.text.InputType
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.view.WindowManager.LayoutParams
import android.view.accessibility.AccessibilityEvent
import android.view.inputmethod.EditorInfo
import android.widget.TextView
import kotlin.math.abs
import org.bloodlang.ui.BloodView

class BubbleService : AccessibilityService() {
    private lateinit var windows: WindowManager
    private lateinit var bubble: BubbleView
    private lateinit var place: LayoutParams
    private lateinit var writer: Handler
    private val main by lazy { Handler(mainLooper) }
    private val unit by lazy { resources.displayMetrics.density }
    private var shown = false
    private var field = ""
    private var visit = 0
    private var microphone: Microphone? = null
    private var panel: View? = null
    private var line: LineView? = null
    private var undo: View? = null

    override fun onCreate() {
        super.onCreate()
        windows = getSystemService(WindowManager::class.java)
        writer = Handler(HandlerThread("writer").apply { start() }.looper)
        getSystemService(NotificationManager::class.java)
            .createNotificationChannel(NotificationChannel(CHANNEL, "Listening", NotificationManager.IMPORTANCE_LOW))
    }

    override fun onServiceConnected() {
        bubble = BubbleView(this)
        place = at(dp(56), dp(56)).apply {
            gravity = Gravity.END or Gravity.CENTER_VERTICAL
            x = dp(8)
        }
        listenForTouch()
        Results.add(this, "bubble turned on, Android ${android.os.Build.VERSION.RELEASE}")
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent) = Unit

    override fun onInterrupt() = stop(insert = false)

    override fun onDestroy() {
        if (::bubble.isInitialized) hide()
        writer.looper.quitSafely()
        super.onDestroy()
    }

    override fun onCreateInputMethod(): InputMethod = object : InputMethod(this) {
        override fun onStartInput(info: EditorInfo, restarting: Boolean) {
            super.onStartInput(info, restarting)
            main.post { entered(info, restarting) }
        }

        override fun onFinishInput() {
            super.onFinishInput()
            main.post { left() }
        }
    }

    private fun entered(info: EditorInfo, restarting: Boolean) {
        val app = info.packageName ?: "unknown app"
        val secret = isSecret(info.inputType)
        if (!restarting || app != field) {
            visit++
            if (info.inputType != InputType.TYPE_NULL) {
                Results.add(this, "$app: ${if (secret) "password field, bubble stays away" else "text field, bubble shown"}")
            }
        }
        field = app
        if (secret || info.inputType == InputType.TYPE_NULL) hide() else show()
    }

    private fun left() {
        visit++
        hide()
    }

    private fun isSecret(type: Int): Boolean {
        val kind = type and InputType.TYPE_MASK_CLASS
        val variation = type and InputType.TYPE_MASK_VARIATION
        return when (kind) {
            InputType.TYPE_CLASS_TEXT -> variation == InputType.TYPE_TEXT_VARIATION_PASSWORD ||
                variation == InputType.TYPE_TEXT_VARIATION_WEB_PASSWORD ||
                variation == InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD
            InputType.TYPE_CLASS_NUMBER -> variation == InputType.TYPE_NUMBER_VARIATION_PASSWORD
            else -> false
        }
    }

    private fun show() {
        if (shown || !::bubble.isInitialized) return
        windows.addView(bubble, place)
        shown = true
    }

    private fun hide() {
        stop(insert = false)
        dropUndo()
        if (!shown) return
        windows.removeView(bubble)
        shown = false
    }

    @SuppressLint("ClickableViewAccessibility")
    private fun listenForTouch() {
        var startY = 0f
        var fromY = 0
        var fromTime = 0L
        var moving = false
        var ending = false
        bubble.setOnTouchListener { _, touch ->
            when (touch.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    startY = touch.rawY
                    fromY = place.y
                    fromTime = touch.eventTime
                    moving = false
                    ending = microphone != null
                    if (!ending) start()
                }
                MotionEvent.ACTION_MOVE -> {
                    val far = touch.rawY - startY
                    if (!moving && !ending && abs(far) > dp(12) && touch.eventTime - fromTime < DRAG_MS) {
                        moving = true
                        stop(insert = false)
                    }
                    if (moving && shown) {
                        place.y = fromY + far.toInt()
                        windows.updateViewLayout(bubble, place)
                    }
                }
                MotionEvent.ACTION_UP -> {
                    val tapped = touch.eventTime - fromTime < TAP_MS
                    if (!moving && (ending || !tapped)) stop(insert = true)
                }
                MotionEvent.ACTION_CANCEL -> stop(insert = false)
            }
            true
        }
    }

    private fun start() {
        if (microphone != null) return
        dropUndo()
        bubble.listening = true
        openPanel()
        try {
            startForeground(NOTICE, notice(), ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE)
        } catch (problem: RuntimeException) {
            Results.add(this, "$field: foreground start refused: ${problem.javaClass.simpleName}")
        }
        microphone = Microphone { level -> main.post { line?.push(level) } }
    }

    private fun stop(insert: Boolean) {
        val open = microphone ?: return
        microphone = null
        bubble.listening = false
        closePanel()
        val summary = open.close()
        stopForeground(STOP_FOREGROUND_REMOVE)
        if (!insert) return
        Results.add(this, "$field: $summary")
        write(field, visit)
    }

    private fun write(app: String, during: Int) {
        writer.post {
            val cursor = inputMethod?.currentInputConnection
            if (cursor == null) {
                Results.add(this, "$app: insert had no cursor")
                return@post
            }
            cursor.commitText(PHRASE, 1, null)
            Thread.sleep(SETTLE_MS)
            val landed = endsWithPhrase()
            Results.add(this, "$app: insert ${told(landed)}")
            if (landed != false) main.post { if (visit == during) offerUndo(app, during) }
        }
    }

    private fun takeBack(app: String, during: Int) {
        dropUndo()
        writer.post {
            if (visit != during || endsWithPhrase() != true) {
                Results.add(this, "$app: undo left alone, the phrase is not beside the cursor")
                return@post
            }
            inputMethod?.currentInputConnection?.deleteSurroundingText(PHRASE.length, 0)
            Thread.sleep(SETTLE_MS)
            Results.add(this, "$app: undo ${if (endsWithPhrase() == false) "worked" else "not confirmed"}")
        }
    }

    private fun endsWithPhrase(): Boolean? {
        val around = inputMethod?.currentInputConnection?.getSurroundingText(PHRASE.length, 0, 0) ?: return null
        return around.text.subSequence(0, around.selectionStart.coerceIn(0, around.text.length)).endsWith(PHRASE)
    }

    private fun told(landed: Boolean?) = when (landed) {
        true -> "worked"
        false -> "did not land"
        null -> "sent, but the app would not show it back"
    }

    private fun offerUndo(app: String, during: Int) {
        dropUndo()
        if (!shown) return
        val chip = TextView(this).apply {
            text = "Undo"
            textSize = 15f
            gravity = Gravity.CENTER
            setTextColor(getColor(R.color.text))
            background = capsule(26f)
            setOnClickListener { takeBack(app, during) }
        }
        windows.addView(chip, at(dp(88), dp(52)).apply {
            gravity = place.gravity
            x = dp(72)
            y = place.y
        })
        undo = chip
        main.postDelayed({ if (undo === chip) dropUndo() }, UNDO_MS)
    }

    private fun dropUndo() {
        undo?.let(windows::removeView)
        undo = null
    }

    private fun openPanel() {
        val blood = getSharedPreferences(CHOICES, MODE_PRIVATE).getBoolean(WITH_BLOOD, false)
        val view = if (blood) {
            System.loadLibrary("rakta")
            BloodView(this).apply { id = R.id.blood }
        } else {
            LineView(this).apply {
                background = capsule(10f)
                line = this
            }
        }
        val tall = if (blood) 150 else 74
        windows.addView(view, at(LayoutParams.MATCH_PARENT, dp(tall)).apply {
            gravity = Gravity.CENTER
            horizontalMargin = 0.03f
            y = place.y - dp(40 + tall / 2)
            flags = flags or LayoutParams.FLAG_NOT_TOUCHABLE
        })
        panel = view
    }

    private fun closePanel() {
        panel?.let(windows::removeView)
        panel = null
        line = null
    }

    private fun at(wide: Int, tall: Int) = LayoutParams(
        wide,
        tall,
        LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
        LayoutParams.FLAG_NOT_FOCUSABLE or LayoutParams.FLAG_NOT_TOUCH_MODAL,
        PixelFormat.TRANSLUCENT,
    )

    private fun capsule(radius: Float) = GradientDrawable().apply {
        setColor(getColor(R.color.overlay))
        setStroke(dp(1), getColor(R.color.overlay_line))
        cornerRadius = radius * unit
    }

    private fun notice() = Notification.Builder(this, CHANNEL)
        .setSmallIcon(android.R.drawable.ic_btn_speak_now)
        .setContentTitle("Rakta is listening")
        .build()

    private fun dp(size: Int) = (size * unit).toInt()

    companion object {
        const val CHOICES = "trial"
        const val WITH_BLOOD = "blood"
        private const val PHRASE = "Rakta bubble test"
        private const val CHANNEL = "listening"
        private const val NOTICE = 1
        private const val DRAG_MS = 300L
        private const val TAP_MS = 350L
        private const val SETTLE_MS = 200L
        private const val UNDO_MS = 4000L
    }
}
