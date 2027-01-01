package io.github.sohamprabhudesai.rakta

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.provider.Settings
import android.text.InputType
import android.view.View
import android.view.WindowInsets
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.Switch
import android.widget.TextView

class TrialActivity : Activity() {
    private lateinit var results: TextView
    private lateinit var hear: Button
    private val unit by lazy { resources.displayMetrics.density }

    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        val page = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(22), dp(22), dp(22), dp(22))
        }
        page.addView(words("Bubble trial", 32f, R.color.text))
        page.addView(words("Hold the bubble in any app, then let go. Or tap it, speak, and tap again. It adds the words “Rakta bubble test”. It measures how loud the sound is and keeps none of it.", 16f, R.color.muted))
        hear = button("1. Allow microphone") { requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), 1) }
        page.addView(hear)
        page.addView(words("Rakta uses Android’s Accessibility permission to see when you tap a text field and to put words at your cursor. It checks the few letters beside the cursor to see that they arrived. It cannot read the rest of your screen, and it stays out of password fields.", 16f, R.color.text))
        page.addView(button("2. Agree and open settings") { startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)) })
        page.addView(words("Try it here", 20f, R.color.text))
        page.addView(entry("Message", InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_MULTI_LINE))
        page.addView(entry("Password", InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD))
        val choices = getSharedPreferences(BubbleService.CHOICES, MODE_PRIVATE)
        page.addView(Switch(this).apply {
            text = "Draw the box with Blood"
            textSize = 16f
            minHeight = dp(52)
            setTextColor(getColor(R.color.text))
            isChecked = choices.getBoolean(BubbleService.WITH_BLOOD, false)
            setOnCheckedChangeListener { _, on -> choices.edit().putBoolean(BubbleService.WITH_BLOOD, on).apply() }
        })
        page.addView(words("Results", 20f, R.color.text))
        results = words("", 14f, R.color.muted)
        page.addView(results)
        setContentView(ScrollView(this).apply {
            addView(page)
            setOnApplyWindowInsetsListener { view, insets ->
                val edge = insets.getInsets(WindowInsets.Type.systemBars() or WindowInsets.Type.ime())
                view.setPadding(edge.left, edge.top, edge.right, edge.bottom)
                insets
            }
        })
    }

    override fun onWindowFocusChanged(focused: Boolean) {
        super.onWindowFocusChanged(focused)
        if (focused) refresh()
    }

    private fun refresh() {
        val allowed = checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED
        hear.isEnabled = !allowed
        hear.text = if (allowed) "1. Microphone allowed" else "1. Allow microphone"
        results.text = Results.read(this).takeLast(30).reversed().joinToString("\n").ifEmpty { "Nothing yet" }
    }

    private fun words(said: String, size: Float, color: Int) = TextView(this).apply {
        text = said
        textSize = size
        setTextColor(getColor(color))
        setPadding(0, dp(10), 0, dp(6))
    }

    private fun button(said: String, press: (View) -> Unit) = Button(this).apply {
        text = said
        isAllCaps = false
        textSize = 16f
        setTextColor(getColor(R.color.text))
        background = GradientDrawable().apply {
            setColor(getColor(R.color.red))
            cornerRadius = 10 * unit
        }
        minHeight = dp(52)
        setOnClickListener(press)
    }

    private fun entry(said: String, type: Int) = EditText(this).apply {
        hint = said
        inputType = type
        minHeight = dp(52)
        setTextColor(getColor(R.color.text))
        setHintTextColor(getColor(R.color.muted))
    }

    private fun dp(size: Int) = (size * unit).toInt()
}
