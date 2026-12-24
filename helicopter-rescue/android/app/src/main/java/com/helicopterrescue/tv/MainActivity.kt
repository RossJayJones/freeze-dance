package com.helicopterrescue.tv

import android.annotation.SuppressLint
import android.content.pm.ApplicationInfo
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.speech.tts.TextToSpeech
import android.util.Log
import android.view.InputDevice
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.webkit.JavascriptInterface
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import org.json.JSONArray
import androidx.activity.ComponentActivity
import androidx.activity.OnBackPressedCallback
import androidx.webkit.WebViewAssetLoader
import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewFeature

/**
 * Shows the web game (web/index.html, packed into the app's assets) full screen.
 * The page is served from https://appassets.androidplatform.net so it gets a real
 * web address, so storage persists.
 *
 * Game controllers: the WebView doesn't report gamepads to the page, so the app turns the
 * stick and D-pad into arrow keys (held down while the stick is held) and the face buttons
 * into OK and Back.
 */
class MainActivity : ComponentActivity() {
    private lateinit var web: WebView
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
    private var wantVoice: String? = null  // asked for by the page before speech was ready
    // Asking the speech engine for its voices takes seconds on the TV, so ask once and keep the answer
    @Volatile private var voiceCache: List<android.speech.tts.Voice>? = null
    @Volatile private var voiceNames = "[]"
    @Volatile private var voiceNow = ""

    // Controller stick and D-pad: the direction held now, as a D-pad key code, or 0
    private val pad = Handler(Looper.getMainLooper())
    private var padDir = 0
    private var padSeen = false

    /** The first time the controller is used, tell the page, so it can show which button goes back */
    private fun markPad() {
        if (padSeen) return
        padSeen = true
        web.evaluateJavascript("document.body.classList.add('pad')", null)
    }
    // The helicopter flies while a direction is held, so the stick acts like a held remote key:
    // a key down when pushed, repeats while held, and a key up when let go.
    private var padDownAt = 0L
    private var padRepeats = 0
    private fun padKey(action: Int, code: Int, repeat: Int) {
        web.dispatchKeyEvent(KeyEvent(padDownAt, SystemClock.uptimeMillis(), action, code, repeat))
    }
    private val padRepeat = object : Runnable {
        override fun run() {
            if (padDir != 0) { padKey(KeyEvent.ACTION_DOWN, padDir, ++padRepeats); pad.postDelayed(this, 200) }
        }
    }
    private fun padRelease() {
        pad.removeCallbacks(padRepeat)
        if (padDir != 0) padKey(KeyEvent.ACTION_UP, padDir, 0)
        padDir = 0
    }

    /** Stick or D-pad (which many controllers send as a "hat" axis) becomes arrow keys, repeating while held */
    override fun dispatchGenericMotionEvent(e: MotionEvent): Boolean {
        if (!e.isFromSource(InputDevice.SOURCE_JOYSTICK) || e.action != MotionEvent.ACTION_MOVE)
            return super.dispatchGenericMotionEvent(e)
        markPad()
        var x = e.getAxisValue(MotionEvent.AXIS_HAT_X)
        var y = e.getAxisValue(MotionEvent.AXIS_HAT_Y)
        if (Math.abs(x) < 0.5f && Math.abs(y) < 0.5f) {
            x = e.getAxisValue(MotionEvent.AXIS_X)
            y = e.getAxisValue(MotionEvent.AXIS_Y)
        }
        val m = Math.max(Math.abs(x), Math.abs(y))
        val dir = when {
            m < (if (padDir != 0) 0.35f else 0.55f) -> 0  // a little stickiness, so it doesn't flicker
            Math.abs(x) > Math.abs(y) -> if (x > 0) KeyEvent.KEYCODE_DPAD_RIGHT else KeyEvent.KEYCODE_DPAD_LEFT
            else -> if (y > 0) KeyEvent.KEYCODE_DPAD_DOWN else KeyEvent.KEYCODE_DPAD_UP
        }
        if (dir != padDir) {
            padRelease()
            padDir = dir
            if (dir != 0) {
                padDownAt = SystemClock.uptimeMillis(); padRepeats = 0
                padKey(KeyEvent.ACTION_DOWN, dir, 0)
                pad.postDelayed(padRepeat, 400)
            }
        }
        return true
    }

    /**
     * Face buttons on a PlayStation-style pad: square (BUTTON_X) is Back; cross, circle, triangle
     * and Start are OK. Circle used to be Back, but it was too easy to hit by mistake.
     */
    override fun dispatchKeyEvent(e: KeyEvent): Boolean {
        when (e.keyCode) {
            KeyEvent.KEYCODE_BUTTON_A, KeyEvent.KEYCODE_BUTTON_B, KeyEvent.KEYCODE_BUTTON_Y, KeyEvent.KEYCODE_BUTTON_START -> {
                markPad()
                web.dispatchKeyEvent(KeyEvent(e.downTime, e.eventTime, e.action, KeyEvent.KEYCODE_ENTER, e.repeatCount))
                // Always say it was handled: otherwise Android sends a fallback DPAD_CENTER too, and the page gets OK twice
                return true
            }
            KeyEvent.KEYCODE_BUTTON_X -> {
                markPad()
                if (e.action == KeyEvent.ACTION_UP) onBackPressedDispatcher.onBackPressed()
                return true
            }
        }
        return super.dispatchKeyEvent(e)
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

        /** The English voices installed on this TV, by name (the page may offer a choice) */
        @JavascriptInterface
        fun voices(): String = voiceNames

        @JavascriptInterface
        fun voice(): String = voiceNow

        @JavascriptInterface
        fun setVoice(name: String) {
            wantVoice = name
            if (ttsReady) voiceCache?.find { it.name == name }?.let { tts?.voice = it; voiceNow = it.name }
        }
    }

    /**
     * Choose the most natural English voice on this TV: highest quality, installed (no network
     * needed, so no delay), preferring US English. A raised pitch makes synthetic voices sound
     * more robotic, so keep it close to normal. Logs the choices (tag HeliRescueTTS) for tuning.
     */
    /** Installed English voices that need no network: American first, then British, then others */
    private fun localVoices() = (try { tts?.voices?.toList() } catch (e: Exception) { null } ?: emptyList())
        .filter {
            // "en-US-language" and the like just stand for the engine's default voice: skip them
            it.locale.language == "en" && !it.isNetworkConnectionRequired && !it.name.endsWith("-language") &&
                !it.features.contains(TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED)
        }
        .sortedWith(compareBy({ when (it.locale.country) { "US" -> 0; "GB" -> 1; else -> 2 } }, { it.name }))

    private fun pickVoice() {
        val t = tts ?: return
        val ok = localVoices()
        voiceCache = ok
        voiceNames = JSONArray(ok.map { it.name }).toString()
        ok.forEach { Log.i("HeliRescueTTS", "${it.name} ${it.locale} quality=${it.quality}") }
        val best = ok.find { it.name == wantVoice }
            ?: ok.maxWithOrNull(compareBy({ it.quality }, { if (it.locale.country == "US") 1 else 0 }, { -it.latency }))
        if (best != null) t.voice = best
        voiceNow = best?.name ?: ""
        Log.i("HeliRescueTTS", "chose ${t.voice?.name}")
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
            setBackgroundColor(0xFF8FD3FF.toInt())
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
        padRelease()
        tts?.stop()
        web.onPause()
    }

    override fun onResume() {
        super.onResume()
        web.onResume()
    }

    override fun onDestroy() {
        ui.removeCallbacksAndMessages(null)
        tts?.shutdown()
        web.destroy()
        super.onDestroy()
    }
}
