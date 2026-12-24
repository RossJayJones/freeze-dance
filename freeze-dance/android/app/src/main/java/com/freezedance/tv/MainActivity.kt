package com.freezedance.tv

import android.annotation.SuppressLint
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.view.View
import android.view.WindowManager
import android.webkit.JavascriptInterface
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.activity.ComponentActivity
import androidx.activity.OnBackPressedCallback
import androidx.activity.result.contract.ActivityResultContracts
import androidx.webkit.WebViewAssetLoader
import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewFeature

/**
 * Shows the web game (web/index.html, packed into the app's assets) full screen.
 * The page is served from https://appassets.androidplatform.net so it gets a real
 * web address: storage, IndexedDB and the YouTube player all need one.
 */
class MainActivity : ComponentActivity() {
    private lateinit var web: WebView
    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var pending: ValueCallback<Array<Uri>>? = null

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

    private val picker = registerForActivityResult(ActivityResultContracts.StartActivityForResult()) { r ->
        val d = r.data
        val uris = when {
            r.resultCode != RESULT_OK || d == null -> null
            d.clipData != null -> Array(d.clipData!!.itemCount) { d.clipData!!.getItemAt(it).uri }
            d.data != null -> arrayOf(d.data!!)
            else -> null
        }
        pending?.onReceiveValue(uris)
        pending = null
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

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)

        tts = TextToSpeech(this) { status ->
            ttsReady = status == TextToSpeech.SUCCESS
            if (ttsReady) {
                tts?.setPitch(1.25f)
                tts?.setSpeechRate(0.95f)
            }
        }

        val assets = WebViewAssetLoader.Builder()
            .addPathHandler("/assets/", WebViewAssetLoader.AssetsPathHandler(this))
            .build()

        // Debug builds can be inspected from chrome://inspect on the computer
        WebView.setWebContentsDebuggingEnabled(applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0)

        web = WebView(this).apply {
            setBackgroundColor(0xFF1F6FD6.toInt())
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

            // "Add our music": hand the page's file input to the system file picker, if the TV has one.
            webChromeClient = object : WebChromeClient() {
                override fun onShowFileChooser(
                    v: WebView, cb: ValueCallback<Array<Uri>>, p: FileChooserParams
                ): Boolean {
                    pending?.onReceiveValue(null)
                    pending = cb
                    val pick = Intent(Intent.ACTION_GET_CONTENT)
                        .setType("audio/*")
                        .addCategory(Intent.CATEGORY_OPENABLE)
                        .putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
                    return try {
                        picker.launch(pick); true
                    } catch (e: ActivityNotFoundException) {
                        pending = null; false
                    }
                }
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
