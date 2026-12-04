package com.codewithmax.usage_collector

import android.content.Context
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.GridLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/**
 * Sperrbildschirm über einer App, deren Tageslimit erreicht ist.
 *
 * Ein Fenster "über anderen Apps" (TYPE_APPLICATION_OVERLAY), kein
 * Activity-Start: Ab Android 15 dürfen Apps aus dem Hintergrund keine
 * Activities mehr öffnen, ein Overlay-Fenster aber schon.
 *
 * Ablauf: gesperrt -> "Mit PIN entsperren" -> PIN (eigenes Zahlenfeld, keine
 * Tastatur nötig) -> 1. Bestätigung -> 2. Bestätigung (Knopf erst nach 3 s
 * aktiv) -> App bis Mitternacht frei.
 */
class BlockOverlay(
    private val context: Context,
    val pkg: String,
    private val store: BlockStore,
    private val onHome: () -> Unit,
    private val onUnlocked: () -> Unit,
) {
    private val wm = context.getSystemService(WindowManager::class.java)
    private val handler = Handler(Looper.getMainLooper())
    private val root = FrameLayout(context)
    private val content = LinearLayout(context)
    private var attached = false
    private var pin = ""

    private val label: String = try {
        val pm = context.packageManager
        pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
    } catch (e: Exception) {
        pkg
    }

    init {
        root.background = GradientDrawable(
            GradientDrawable.Orientation.TL_BR,
            intArrayOf(0xFF2F5D8A.toInt(), 0xFF6A4FB0.toInt()),
        )
        content.orientation = LinearLayout.VERTICAL
        // Mittig, auch senkrecht (ScrollView füllt den Bildschirm)
        content.gravity = Gravity.CENTER
        content.setPadding(dp(28), dp(56), dp(28), dp(40))
        val scroll = ScrollView(context).apply {
            isFillViewport = true
            addView(content, ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        }
        root.addView(scroll, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
    }

    val isShown get() = attached

    fun show(usedMs: Long, limitMin: Int) {
        if (attached) return
        showBlocked(usedMs, limitMin)
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            // Nicht fokussierbar: eigenes Zahlenfeld statt Tastatur
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT,
        )
        // Ganzer Bildschirm, auch hinter Navigationsleiste und Kamera-Aussparung
        // (sonst schaut unten ein Streifen der gesperrten App durch)
        if (Build.VERSION.SDK_INT >= 30) params.fitInsetsTypes = 0
        if (Build.VERSION.SDK_INT >= 28) {
            params.layoutInDisplayCutoutMode =
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }
        try {
            wm.addView(root, params)
            attached = true
        } catch (e: Exception) {
            attached = false // Berechtigung fehlt o. ä.
        }
    }

    fun hide() {
        handler.removeCallbacksAndMessages(null)
        if (!attached) return
        try {
            wm.removeView(root)
        } catch (e: Exception) {
            // schon weg
        }
        attached = false
    }

    // ---------- Zustände ----------

    private fun showBlocked(usedMs: Long, limitMin: Int) {
        content.removeAllViews()
        appIcon()
        title("Limit erreicht")
        body(
            "Du hast $label heute schon ${format(usedMs / 60_000)} genutzt, " +
                "dein Limit ist ${format(limitMin.toLong())}. $label ist bis Mitternacht gesperrt.",
        )
        spacer(28)
        primary("Zum Startbildschirm") { onHome() }
        spacer(8)
        secondary("Mit PIN entsperren") { showPin(null) }
    }

    private fun showPin(message: String?) {
        content.removeAllViews()
        pin = ""
        appIcon()
        title("Sperr-PIN eingeben")
        val dots = body("")
        val info = body(message ?: "Um $label heute wieder zu nutzen")
        fun refresh() {
            dots.text = if (pin.isEmpty()) "○ ○ ○ ○" else pin.map { "●" }.joinToString(" ")
        }
        refresh()
        dots.setTextSize(TypedValue.COMPLEX_UNIT_SP, 28f)
        spacer(12)
        val grid = GridLayout(context).apply { columnCount = 3 }
        val keys = listOf("1", "2", "3", "4", "5", "6", "7", "8", "9", "⌫", "0", "OK")
        for (k in keys) {
            grid.addView(
                key(k) {
                    when (k) {
                        "⌫" -> if (pin.isNotEmpty()) pin = pin.dropLast(1)
                        "OK" -> if (pin.length >= 4) check(info) else info.text = "Mindestens 4 Ziffern"
                        else -> if (pin.length < 8) pin += k
                    }
                    refresh()
                },
            )
        }
        content.addView(grid, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        spacer(16)
        secondary("Abbrechen") { backToBlocked() }
    }

    /** PIN im Hintergrund prüfen (PBKDF2 dauert einen Moment). */
    private fun check(info: TextView) {
        val entered = pin
        info.text = "Wird geprüft …"
        Thread {
            val (ok, wait) = store.verifyPin(entered)
            handler.post {
                when {
                    ok -> showConfirm1()
                    wait > 0 -> showPin("Zu viele Versuche. Warte $wait Sekunden.")
                    else -> showPin("Falsche PIN")
                }
            }
        }.start()
    }

    private fun showConfirm1() {
        content.removeAllViews()
        appIcon()
        title("Wirklich entsperren?")
        body("$label ist gesperrt, weil dein Tageslimit erreicht ist. Entsperrst du jetzt, ist $label bis Mitternacht frei.")
        spacer(28)
        primary("Weiter") { showConfirm2() }
        spacer(8)
        secondary("Nein, gesperrt lassen") { backToBlocked() }
    }

    private fun showConfirm2() {
        content.removeAllViews()
        appIcon()
        title("Ganz sicher?")
        body("Letzte Bestätigung: $label heute ohne Limit nutzen.")
        spacer(28)
        var left = 3
        val confirm = primary("Ja, $label entsperren ($left)") {
            store.unlockToday(pkg, todayKey())
            onUnlocked()
        }
        confirm.isEnabled = false
        confirm.alpha = 0.5f
        // Knopf erst nach 3 Sekunden aktiv, damit man nicht aus Versehen tippt
        val tick = object : Runnable {
            override fun run() {
                left--
                if (left > 0) {
                    confirm.text = "Ja, $label entsperren ($left)"
                    handler.postDelayed(this, 1000)
                } else {
                    confirm.text = "Ja, $label entsperren"
                    confirm.isEnabled = true
                    confirm.alpha = 1f
                }
            }
        }
        handler.postDelayed(tick, 1000)
        spacer(8)
        secondary("Nein, gesperrt lassen") { backToBlocked() }
    }

    private fun backToBlocked() {
        handler.removeCallbacksAndMessages(null)
        content.removeAllViews()
        appIcon()
        title("Limit erreicht")
        body("$label ist bis Mitternacht gesperrt.")
        spacer(28)
        primary("Zum Startbildschirm") { onHome() }
        spacer(8)
        secondary("Mit PIN entsperren") { showPin(null) }
    }

    // ---------- Bausteine ----------

    private fun appIcon() {
        val icon = try {
            context.packageManager.getApplicationIcon(pkg)
        } catch (e: Exception) {
            null
        }
        if (icon != null) {
            val view = ImageView(context).apply { setImageDrawable(icon) }
            content.addView(view, LinearLayout.LayoutParams(dp(72), dp(72)).apply { bottomMargin = dp(20) })
        }
    }

    private fun title(text: String) = TextView(context).apply {
        this.text = text
        setTextColor(Color.WHITE)
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 28f)
        typeface = Typeface.DEFAULT_BOLD
        gravity = Gravity.CENTER
        content.addView(this, wrap().apply { bottomMargin = dp(12) })
    }

    private fun body(text: String) = TextView(context).apply {
        this.text = text
        setTextColor(0xDDFFFFFF.toInt())
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
        gravity = Gravity.CENTER
        setLineSpacing(0f, 1.2f)
        content.addView(this, wrap())
    }

    private fun primary(text: String, onClick: () -> Unit) = TextView(context).apply {
        this.text = text
        setTextColor(0xFF2F5D8A.toInt())
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
        typeface = Typeface.DEFAULT_BOLD
        gravity = Gravity.CENTER
        setPadding(dp(24), dp(16), dp(24), dp(16))
        background = pill(Color.WHITE)
        setOnClickListener { if (isEnabled) onClick() }
        content.addView(this, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))
    }

    private fun secondary(text: String, onClick: () -> Unit) = TextView(context).apply {
        this.text = text
        setTextColor(Color.WHITE)
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
        gravity = Gravity.CENTER
        setPadding(dp(24), dp(14), dp(24), dp(14))
        background = pill(0x26FFFFFF)
        setOnClickListener { onClick() }
        content.addView(this, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))
    }

    private fun key(text: String, onClick: () -> Unit) = TextView(context).apply {
        this.text = text
        setTextColor(Color.WHITE)
        setTextSize(TypedValue.COMPLEX_UNIT_SP, if (text == "OK") 18f else 24f)
        typeface = Typeface.DEFAULT_BOLD
        gravity = Gravity.CENTER
        background = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(0x26FFFFFF)
        }
        setOnClickListener { onClick() }
        layoutParams = GridLayout.LayoutParams().apply {
            width = dp(72)
            height = dp(72)
            setMargins(dp(8), dp(8), dp(8), dp(8))
        }
    }

    private fun spacer(heightDp: Int) =
        content.addView(View(context), LinearLayout.LayoutParams(1, dp(heightDp)))

    private fun wrap() = LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT,
        LinearLayout.LayoutParams.WRAP_CONTENT,
    )

    private fun pill(color: Int) = GradientDrawable().apply {
        cornerRadius = dp(100).toFloat()
        setColor(color)
    }

    private fun dp(v: Int) = TypedValue.applyDimension(
        TypedValue.COMPLEX_UNIT_DIP,
        v.toFloat(),
        context.resources.displayMetrics,
    ).toInt()

    private fun format(minutes: Long): String {
        val h = minutes / 60
        val m = minutes % 60
        return when {
            h == 0L -> "$m min"
            m == 0L -> "$h h"
            else -> "$h h $m min"
        }
    }
}

/** Heutiger Tag als yyyymmdd (wie dayKey in Dart). */
fun todayKey(now: Long = System.currentTimeMillis()): Int {
    val c = java.util.Calendar.getInstance().apply { timeInMillis = now }
    return c.get(java.util.Calendar.YEAR) * 10000 +
        (c.get(java.util.Calendar.MONTH) + 1) * 100 +
        c.get(java.util.Calendar.DAY_OF_MONTH)
}
