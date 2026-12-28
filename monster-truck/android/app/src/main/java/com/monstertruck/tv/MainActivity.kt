package com.monstertruck.tv

import android.annotation.SuppressLint
import android.content.pm.ApplicationInfo
import android.hardware.input.InputManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.util.Log
import android.view.InputDevice
import android.view.InputEvent
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.webkit.JavascriptInterface
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.activity.ComponentActivity
import androidx.activity.OnBackPressedCallback
import androidx.webkit.WebViewAssetLoader
import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewFeature
import kotlin.math.abs
import kotlin.math.max

/**
 * Shows the web game (web/index.html, packed into the app's assets) full screen.
 * The page is served from https://appassets.androidplatform.net so it gets a real
 * web address, so storage persists.
 *
 * Game controllers: the WebView doesn't report gamepads to the page, so the app turns the
 * stick and D-pad into held arrow keys, the face buttons into OK and Back, and the triggers into
 * the two trick keys.
 */
class MainActivity : ComponentActivity() {
    private lateinit var web: WebView
    private val inputManager by lazy { getSystemService(INPUT_SERVICE) as InputManager }
    private var tts: TextToSpeech? = null
    private var ttsReady = false

    // The Funny Monkey splash (the window background) stays up until the page has drawn its intro
    private val ui = Handler(Looper.getMainLooper())
    private var shown = false
    private val showAnyway = Runnable { showPage() }

    /** Swap the native splash for the page: show the WebView, then drop the splash picture */
    private fun showPage() {
        if (shown) return
        shown = true
        ui.removeCallbacks(showAnyway)
        web.visibility = View.VISIBLE
        web.requestFocus()
        web.settings.offscreenPreRaster = false
        window.setBackgroundDrawableResource(R.color.stage)
    }


    // ---- Driving: which arrows are held ----
    // The truck drives while an arrow is held, and two arrows drive diagonally, so the page must hear
    // a key-down for each arrow when it's pushed, repeats while it's held (it lets go of an arrow it
    // hasn't heard for 900 ms) and a key-up when it's released. Android repeats only the last key
    // pressed, and a stick not at all, so the app keeps track and does the repeating for every arrow.

    private enum class Arrow(val key: String) { LEFT("ArrowLeft"), RIGHT("ArrowRight"), UP("ArrowUp"), DOWN("ArrowDown") }

    private var stickArrows = emptySet<Arrow>()    // from the stick, or a D-pad sent as a "hat" axis
    private val keyArrows = mutableSetOf<Arrow>()  // from the remote, or a D-pad sent as keys
    private var sentArrows = emptySet<Arrow>()     // what the page has been told is held
    private val okKeys = mutableSetOf<Int>()       // the OK buttons held now

    private val arrowRepeat = object : Runnable {
        override fun run() {
            sentArrows.forEach { sendArrow("keydown", it, true) }
            if (sentArrows.isNotEmpty()) ui.postDelayed(this, REPEAT_MS)
        }
    }

    /**
     * Arrows go to the page as script-made key events, not through web.dispatchKeyEvent, because the
     * WebView may drop the repeat flag. The page needs it: an arrow still held when the big jump is
     * set up mustn't start the jump, but a fresh press should.
     */
    private fun sendArrow(type: String, a: Arrow, repeat: Boolean) = sendKey(type, a.key, repeat)

    private fun sendKey(type: String, key: String, repeat: Boolean) {
        web.evaluateJavascript(
            "document.dispatchEvent(new KeyboardEvent('$type',{key:'$key',repeat:$repeat,bubbles:true,cancelable:true}))", null)
    }

    /** Tell the page what has changed: let go of the old arrows first, then push the new ones */
    private fun updateArrows() {
        val now = stickArrows + keyArrows
        if (now == sentArrows) return
        (sentArrows - now).forEach { sendArrow("keyup", it, false) }
        (now - sentArrows).forEach { sendArrow("keydown", it, false) }
        sentArrows = now
        ui.removeCallbacks(arrowRepeat)
        if (now.isNotEmpty()) ui.postDelayed(arrowRepeat, REPEAT_MS)
    }

    // ---- Tricks: circle, triangle, and the triggers and shoulder buttons ----
    // Circle and triangle go to the page as its C and T keys, with a down and an up. The page decides
    // what they do: tricks while driving, OK everywhere else. As extras, the right shoulder side is a
    // backflip (F) and the left a donut (D). Pads send a trigger as a key, as an axis, or as both, so
    // a side counts as held while any of them says so, and the page hears one key-down for the pull.

    private enum class Trick(val key: String) { FLIP("f"), DONUT("d"), CIRCLE("c"), TRIANGLE("t") }

    private class Side { val keys = mutableSetOf<Int>(); var axis = false; var sent = false }
    private val sides = Trick.values().associateWith { Side() }

    private fun updateTricks() = sides.forEach { (trick, s) ->
        val held = s.axis || s.keys.isNotEmpty()
        if (held != s.sent) {
            s.sent = held
            sendKey(if (held) "keydown" else "keyup", trick.key, false)
        }
    }

    /**
     * The page shows which button does which trick, but only while a controller is in use. A remote may
     * call itself a gamepad too, so look for a stick.
     */
    private fun tellPad(e: InputEvent) {
        val pad = e.device?.supportsSource(InputDevice.SOURCE_JOYSTICK) == true
        web.evaluateJavascript("window.mtPad&&mtPad($pad)", null)
    }

    /** A trigger's travel, 0 to 1. It counts from half way, and must come most of the way back before it counts again */
    private fun pulled(e: MotionEvent, was: Boolean, vararg axes: Int) =
        axes.maxOf { e.getAxisValue(it) } > (if (was) 0.25f else 0.5f)

    /** Let go of everything, when the app is left or the controller drops out, so the truck can't drive on alone */
    private fun releaseAll() {
        stickArrows = emptySet()
        keyArrows.clear()
        updateArrows()
        sides.values.forEach { it.keys.clear(); it.axis = false }
        updateTricks()
        if (okKeys.isNotEmpty()) { okKeys.clear(); sendOk(KeyEvent.ACTION_UP) }
    }

    /** The arrows for a stick position: eight ways. A held arrow lets go a little later than it starts, so it doesn't flicker */
    private fun arrowsFor(x: Float, y: Float): Set<Arrow> {
        val m = max(abs(x), abs(y))
        if (m < (if (stickArrows.isEmpty()) 0.5f else 0.35f)) return emptySet()
        // The smaller part of a push counts once it's about half of the bigger one
        fun on(v: Float, a: Arrow) = v > 0 && v >= m * (if (a in stickArrows) 0.36f else 0.48f)
        return buildSet {
            if (on(-x, Arrow.LEFT)) add(Arrow.LEFT)
            if (on(x, Arrow.RIGHT)) add(Arrow.RIGHT)
            if (on(-y, Arrow.UP)) add(Arrow.UP)
            if (on(y, Arrow.DOWN)) add(Arrow.DOWN)
        }
    }

    override fun dispatchGenericMotionEvent(e: MotionEvent): Boolean {
        if (!e.isFromSource(InputDevice.SOURCE_JOYSTICK) || e.action != MotionEvent.ACTION_MOVE)
            return super.dispatchGenericMotionEvent(e)
        sides.getValue(Trick.DONUT).run { axis = pulled(e, axis, MotionEvent.AXIS_LTRIGGER, MotionEvent.AXIS_BRAKE) }
        sides.getValue(Trick.FLIP).run { axis = pulled(e, axis, MotionEvent.AXIS_RTRIGGER, MotionEvent.AXIS_GAS) }
        updateTricks()
        var x = e.getAxisValue(MotionEvent.AXIS_HAT_X)
        var y = e.getAxisValue(MotionEvent.AXIS_HAT_Y)
        if (abs(x) < 0.5f && abs(y) < 0.5f) {
            x = e.getAxisValue(MotionEvent.AXIS_X)
            y = e.getAxisValue(MotionEvent.AXIS_Y)
        }
        val before = stickArrows
        stickArrows = arrowsFor(x, y)
        if (before.isEmpty() && stickArrows.isNotEmpty()) tellPad(e)
        updateArrows()
        return true
    }

    private fun sendOk(action: Int) = web.dispatchKeyEvent(KeyEvent(action, KeyEvent.KEYCODE_ENTER))

    /**
     * Arrows are tracked as above. On a PlayStation-style pad, square (BUTTON_X) is Back;
     * cross and Start are OK, like the remote's OK. Circle and triangle are tricks, see above.
     *
     * Holding OK is one press: the page gets one key-down and one key-up, and none of Android's
     * repeats. They can reach the page without the repeat flag, and it would honk for each.
     *
     * Always say a translated key was handled: otherwise Android sends a fallback key too, and the
     * page gets OK twice.
     */
    override fun dispatchKeyEvent(e: KeyEvent): Boolean {
        if (e.action == KeyEvent.ACTION_DOWN && e.repeatCount == 0) tellPad(e)
        val arrow = when (e.keyCode) {
            KeyEvent.KEYCODE_DPAD_LEFT -> Arrow.LEFT
            KeyEvent.KEYCODE_DPAD_RIGHT -> Arrow.RIGHT
            KeyEvent.KEYCODE_DPAD_UP -> Arrow.UP
            KeyEvent.KEYCODE_DPAD_DOWN -> Arrow.DOWN
            else -> null
        }
        if (arrow != null) {
            if (e.action == KeyEvent.ACTION_DOWN) keyArrows.add(arrow)
            else if (e.action == KeyEvent.ACTION_UP) keyArrows.remove(arrow)
            updateArrows()
            return true
        }
        val trick = when (e.keyCode) {
            KeyEvent.KEYCODE_BUTTON_R1, KeyEvent.KEYCODE_BUTTON_R2 -> Trick.FLIP
            KeyEvent.KEYCODE_BUTTON_L1, KeyEvent.KEYCODE_BUTTON_L2 -> Trick.DONUT
            KeyEvent.KEYCODE_BUTTON_B -> Trick.CIRCLE
            KeyEvent.KEYCODE_BUTTON_Y -> Trick.TRIANGLE
            else -> null
        }
        if (trick != null) {
            val keys = sides.getValue(trick).keys
            if (e.action == KeyEvent.ACTION_DOWN) keys.add(e.keyCode)
            else if (e.action == KeyEvent.ACTION_UP) keys.remove(e.keyCode)
            updateTricks()
            return true
        }
        when (e.keyCode) {
            KeyEvent.KEYCODE_DPAD_CENTER, KeyEvent.KEYCODE_ENTER, KeyEvent.KEYCODE_NUMPAD_ENTER,
            KeyEvent.KEYCODE_BUTTON_A, KeyEvent.KEYCODE_BUTTON_START -> {
                if (e.action == KeyEvent.ACTION_DOWN) {
                    if (okKeys.add(e.keyCode) && okKeys.size == 1) sendOk(KeyEvent.ACTION_DOWN)
                } else if (e.action == KeyEvent.ACTION_UP) {
                    if (okKeys.remove(e.keyCode) && okKeys.isEmpty()) sendOk(KeyEvent.ACTION_UP)
                }
                return true
            }
            KeyEvent.KEYCODE_BUTTON_X -> {
                if (e.action == KeyEvent.ACTION_UP) onBackPressedDispatcher.onBackPressed()
                return true
            }
        }
        return super.dispatchKeyEvent(e)
    }

    /** A controller that switches off while the stick is pushed never says it was let go */
    private val devices = object : InputManager.InputDeviceListener {
        override fun onInputDeviceAdded(id: Int) {}
        override fun onInputDeviceChanged(id: Int) {}
        override fun onInputDeviceRemoved(id: Int) = releaseAll()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (!hasFocus) releaseAll()
    }

    /** What the page calls instead of speechSynthesis, which the WebView lacks */
    inner class Bridge {
        @JavascriptInterface
        fun speak(text: String) {
            if (ttsReady) tts?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "say")
        }

        @JavascriptInterface
        fun stop() {
            tts?.stop()
        }

        /** The page has drawn the first frame of its intro: show the page once that frame is ready */
        @JavascriptInterface
        fun ready() {
            ui.post {
                if (WebViewFeature.isFeatureSupported(WebViewFeature.VISUAL_STATE_CALLBACK))
                    WebViewCompat.postVisualStateCallback(web, 0L) { showPage() }
                else showPage()
            }
        }
    }

    /**
     * Choose the most natural English voice on this TV, as Helicopter Rescue does: highest
     * quality, installed (no network needed, so no delay), preferring US English. A raised pitch
     * makes synthetic voices sound more robotic, so keep it close to normal. Logs (tag TruckTTS).
     */
    private fun pickVoice() {
        val t = tts ?: return
        val ok = (try { t.voices?.toList() } catch (e: Exception) { null } ?: emptyList())
            .filter {
                // "en-US-language" and the like just stand for the engine's default voice: skip them
                it.locale.language == "en" && !it.isNetworkConnectionRequired && !it.name.endsWith("-language") &&
                    !it.features.contains(TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED)
            }
        ok.forEach { Log.i("TruckTTS", "${it.name} ${it.locale} quality=${it.quality}") }
        val best = ok.maxWithOrNull(compareBy({ it.quality }, { if (it.locale.country == "US") 1 else 0 }, { -it.latency }))
        if (best != null) t.voice = best
        Log.i("TruckTTS", "chose ${t.voice?.name}")
        t.setPitch(1.05f)
        t.setSpeechRate(0.95f)
    }

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)

        tts = TextToSpeech(this) { status ->
            ttsReady = status == TextToSpeech.SUCCESS
            if (ttsReady) pickVoice()
        }

        val assets = WebViewAssetLoader.Builder()
            .addPathHandler("/assets/", WebViewAssetLoader.AssetsPathHandler(this))
            .build()

        // Debug builds can be inspected from chrome://inspect on the computer
        WebView.setWebContentsDebuggingEnabled(applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0)

        web = WebView(this).apply {
            setBackgroundColor(0xFF2C3F40.toInt())
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            settings.mediaPlaybackRequiresUserGesture = false
            settings.allowFileAccess = false
            // Hidden behind the splash until the page is ready; pre-raster lets it draw while hidden
            visibility = View.INVISIBLE
            settings.offscreenPreRaster = true
            addJavascriptInterface(Bridge(), "AndroidTV")

            webViewClient = object : WebViewClient() {
                override fun shouldInterceptRequest(v: WebView, r: WebResourceRequest): WebResourceResponse? =
                    assets.shouldInterceptRequest(r.url)

                // Keep the game on screen: never let the page navigate away to another site.
                override fun shouldOverrideUrlLoading(v: WebView, r: WebResourceRequest): Boolean =
                    r.isForMainFrame && r.url.host != WebViewAssetLoader.DEFAULT_DOMAIN
            }
        }
        setContentView(web)
        inputManager.registerInputDeviceListener(devices, ui)
        ui.postDelayed(showAnyway, 5000)  // in case the page never says it is ready
        web.loadUrl("https://${WebViewAssetLoader.DEFAULT_DOMAIN}/assets/index.html")

        // Remote's Back: the game goes back a screen; on the first screen it leaves the app.
        onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() {
                web.evaluateJavascript("window.fdBack ? fdBack() : false") { handled ->
                    if (handled != "true") finish()
                }
            }
        })
    }

    override fun onPause() {
        super.onPause()
        releaseAll()
        tts?.stop()
        web.onPause()
    }

    override fun onResume() {
        super.onResume()
        web.onResume()
    }

    override fun onDestroy() {
        inputManager.unregisterInputDeviceListener(devices)
        ui.removeCallbacksAndMessages(null)
        tts?.shutdown()
        web.destroy()
        super.onDestroy()
    }

    private companion object {
        /** How often held arrows are repeated to the page: well inside its 900 ms limit */
        const val REPEAT_MS = 200L
    }
}
