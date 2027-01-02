package com.godot.game;

import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.res.Configuration;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.RectF;
import android.graphics.drawable.ColorDrawable;
import android.media.AudioAttributes;
import android.media.AudioFormat;
import android.media.AudioManager;
import android.media.AudioTrack;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.SystemClock;
import android.speech.tts.TextToSpeech;
import android.speech.tts.Voice;
import android.util.Log;
import android.view.InputDevice;
import android.view.KeyEvent;
import android.view.View;
import android.view.ViewGroup;
import android.view.WindowManager;
import android.widget.FrameLayout;

import androidx.activity.EdgeToEdge;

import org.godotengine.godot.Godot;
import org.godotengine.godot.GodotActivity;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.MissingResourceException;
import java.util.Set;

/**
 * The Android side of the game. It replaces the GodotApp.java in Godot's Android template (build.sh puts it there),
 * and adds what a TV needs: a splash that moves, speech, the remote's keys, and the picture quality from the launch
 * command. The same app runs on phones and tablets. The game calls isTv, ready, say, hush, option, soundDelay,
 * okAge, okHeld and okRepeats.
 */
public class GodotApp extends GodotActivity {
	private static final String TAG = "ED2D";

	// ---- Godot's own start-up, as in its template ----

	private final Runnable updateWindowAppearance = () -> {
		Godot godot = getGodot();
		if (godot != null) {
			godot.enableImmersiveMode(godot.isInImmersiveMode(), true);
			godot.enableEdgeToEdge(godot.isInEdgeToEdgeMode(), true);
			godot.setSystemBarsAppearance();
		}
	};

	@Override
	public void onCreate(Bundle state) {
		EdgeToEdge.enable(this);
		setVolumeControlStream(AudioManager.STREAM_MUSIC);      // the volume keys always change the game's sound
		startVoice();
		super.onCreate(state);
		if (!isTv() && Build.VERSION.SDK_INT >= 28) {
			WindowManager.LayoutParams p = getWindow().getAttributes();
			p.layoutInDisplayCutoutMode = Build.VERSION.SDK_INT >= 30 ? WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
					: WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES;
			getWindow().setAttributes(p);
		}
		if (state == null) showCover();
	}

	/** On a phone the picture goes right under the camera: otherwise Godot leaves a black strip there. scripts/screen.gd keeps the
	 *  buttons clear of it. This is the same as Godot's export setting "edge to edge", but the TV is left as it was. */
	@Override
	public List<String> getCommandLine() {
		List<String> all = new ArrayList<>(super.getCommandLine());
		if (!isTv() && !all.contains("--edge_to_edge")) all.add("--edge_to_edge");
		return all;
	}

	@Override
	public void onResume() {
		super.onResume();
		updateWindowAppearance.run();
	}

	@Override
	public void onGodotMainLoopStarted() {
		super.onGodotMainLoopStarted();
		runOnUiThread(updateWindowAppearance);
	}

	@Override
	public void onPause() {
		hush();
		super.onPause();
	}

	@Override
	public void onDestroy() {
		voiceJobs.post(() -> {
			if (tts != null) tts.shutdown();
			voiceThread.quitSafely();
		});
		super.onDestroy();
	}

	/** A TV, rather than a phone or a tablet */
	public boolean isTv() {
		return (getResources().getConfiguration().uiMode & Configuration.UI_MODE_TYPE_MASK) == Configuration.UI_MODE_TYPE_TELEVISION
				|| getPackageManager().hasSystemFeature(PackageManager.FEATURE_LEANBACK);
	}

	// ---- The splash ----
	// Getting the graphics ready takes this TV many seconds, and the game's own drawing stops meanwhile. So the Funny
	// Monkey's picture goes in a view of its own on top, with three hopping dots, drawn by Android rather than the game.
	// It's the picture the game's intro starts from, so taking it away doesn't show.

	private View cover;

	private void showCover() {
		FrameLayout f = new FrameLayout(this);
		if (isTv()) f.setBackgroundResource(getResources().getIdentifier("fm_splash", "drawable", getPackageName()));
		else f.addView(new Picture(this));
		f.addView(new Dots(this));
		cover = f;
		addContentView(f, new ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
		// if the game never says it's ready, let whatever there is be seen
		f.postDelayed(this::ready, 120000);
	}

	/** The game has drawn everything once, and its intro is on the screen under the cover */
	public void ready() {
		runOnUiThread(() -> {
			if (cover == null) return;
			final View c = cover;
			cover = null;
			getWindow().setBackgroundDrawable(new ColorDrawable(0xff1f4a50));
			c.animate().alpha(0f).setDuration(160).withEndAction(() -> ((ViewGroup) c.getParent()).removeView(c));
			Log.i(TAG, "cover off, " + (SystemClock.elapsedRealtime() - android.os.Process.getStartElapsedRealtime()) + " ms after the start");
		});
	}

	/** The Funny Monkey on a screen of any shape, as scripts/intro.gd draws it: the badge in the middle of a 16:9 part, over a
	 *  background that fills the rest. The TV's own picture (fm_splash.xml) is made for its exact size. */
	private static class Picture extends View {
		private final Paint paint = new Paint(Paint.FILTER_BITMAP_FLAG);
		private final Bitmap back, badge;

		Picture(Context c) {
			super(c);
			back = load(c, "fm_splash_bg");
			badge = load(c, "fm_splash_badge");
		}

		private static Bitmap load(Context c, String name) {
			return BitmapFactory.decodeResource(c.getResources(), c.getResources().getIdentifier(name, "drawable", c.getPackageName()));
		}

		private void draw(Canvas c, Bitmap b, float wide, float high) {
			float x = getWidth() / 2f, y = getHeight() / 2f;
			if (b != null) c.drawBitmap(b, null, new RectF(x - wide / 2, y - high / 2, x + wide / 2, y + high / 2), paint);
		}

		@Override
		protected void onDraw(Canvas c) {
			float fill = Math.max(getWidth() / 16f, getHeight() / 9f), fit = Math.min(getWidth() / 16f, getHeight() / 9f);
			c.drawColor(0xff1f4a50);
			draw(c, back, 16 * fill, 9 * fill);
			draw(c, badge, 8 * fit, 8 * fit);
		}
	}

	private static class Dots extends View {
		private final Paint fill = new Paint(Paint.ANTI_ALIAS_FLAG);
		private final Paint ink = new Paint(Paint.ANTI_ALIAS_FLAG);
		private final long from = SystemClock.uptimeMillis();

		Dots(Context c) {
			super(c);
			fill.setColor(Color.rgb(0xfb, 0xf0, 0xd6));
			ink.setColor(Color.rgb(0x2b, 0x1d, 0x16));
		}

		@Override
		protected void onDraw(Canvas c) {
			float u = Math.min(getWidth() / 960f, getHeight() / 540f), top = (getHeight() - 540 * u) / 2;
			float t = (SystemClock.uptimeMillis() - from) / 1000f;
			for (int i = 0; i < 3; i++) {
				float hop = Math.max(0f, (float) Math.sin(t * 5.2 - i * 0.9));
				float x = getWidth() / 2f + (i - 1) * 25 * u, y = top + (526 - hop * 11) * u;
				c.drawCircle(x + u, y + 1.5f * u, 7.5f * u, ink);
				c.drawCircle(x, y, 6f * u, fill);
			}
			postInvalidateOnAnimation();
		}
	}

	// ---- Picture quality ----

	/** An extra from the launch command, such as --es level low, or "" if it wasn't given. A new launch replaces it. */
	public String option(String name) {
		Intent i = getIntent();
		String v = i == null ? null : i.getStringExtra(name);
		return v == null ? "" : v;
	}

	// ---- Speech ----
	// Godot has speech of its own, but on Android it asks for the whole list of voices again before every line,
	// on the thread that draws. That takes about a second on the family's TV. Here the voice is picked once, and
	// everything happens on a thread of its own.

	private final HandlerThread voiceThread = new HandlerThread("voice");
	private Handler voiceJobs;
	private TextToSpeech tts;
	private boolean voiceReady;
	private boolean noVoice;         // there is none on this device, so nothing is ever waited for
	private String waiting;          // asked for before the voice was ready
	private long waitingSince;

	private void startVoice() {
		voiceThread.start();
		voiceJobs = new Handler(voiceThread.getLooper());
		voiceJobs.post(() -> tts = new TextToSpeech(getApplicationContext(), status -> voiceJobs.post(() -> {
			if (status != TextToSpeech.SUCCESS) {
				Log.w(TAG, "no speech on this device");
				noVoice = true;
				return;
			}
			pickVoice();
			voiceReady = true;
			if (waiting != null && SystemClock.uptimeMillis() - waitingSince < 3000) speakNow(waiting);
			waiting = null;
		})));
	}

	/** The best installed English voice, US if there's a choice, as the other games do */
	private void pickVoice() {
		long t = SystemClock.uptimeMillis();
		Voice best = null;
		int score = -1;
		try {
			Set<Voice> all = tts.getVoices();
			if (all != null) for (Voice v : all) {
				if (v == null || !english(v.getLocale()) || v.isNetworkConnectionRequired() || v.getName().endsWith("-language")
						|| (v.getFeatures() != null && v.getFeatures().contains(TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED))) continue;
				int s = v.getQuality() * 10 + (american(v.getLocale()) ? 1 : 0);
				if (s > score) {
					score = s;
					best = v;
				}
			}
			if (best != null) tts.setVoice(best);
			else useDefault(all);
		} catch (RuntimeException e) {
			Log.w(TAG, "keeping the default voice", e);
		}
		tts.setPitch(1.05f);
		tts.setSpeechRate(0.95f);
		Log.i(TAG, "voice " + (best == null ? "default" : best.getName()) + ", chosen in " + (SystemClock.uptimeMillis() - t) + " ms");
	}

	/** Some makers' speech engines, Samsung's for one, say "eng" and "USA" where Google's says "en" and "US" */
	private static boolean english(Locale l) {
		if (l == null) return false;
		if ("en".equals(l.getLanguage()) || "eng".equals(l.getLanguage())) return true;
		try {
			return "eng".equals(l.getISO3Language());
		} catch (MissingResourceException e) {
			return false;
		}
	}

	private static boolean american(Locale l) {
		return "US".equals(l.getCountry()) || "USA".equals(l.getCountry());
	}

	/** No English voice was found by name. Ask for English, and otherwise stay with whatever voice the phone uses. */
	private void useDefault(Set<Voice> all) {
		Voice now = tts.getVoice();
		if (now == null || !english(now.getLocale())) {
			if (tts.isLanguageAvailable(Locale.US) >= TextToSpeech.LANG_AVAILABLE) tts.setLanguage(Locale.US);
			else if (tts.isLanguageAvailable(Locale.ENGLISH) >= TextToSpeech.LANG_AVAILABLE) tts.setLanguage(Locale.ENGLISH);
		}
		now = tts.getVoice();
		StringBuilder s = new StringBuilder();
		int n = 0;
		if (all != null) for (Voice v : all) if (v != null && n++ < 6) s.append(' ').append(v.getName()).append('=').append(v.getLocale());
		Log.w(TAG, "no English voice by name among " + (all == null ? "no list" : all.size() + ":" + s) + ". Using " + (now == null ? "the default" : now.getName()));
	}

	private void speakNow(String text) {
		tts.speak(text, TextToSpeech.QUEUE_FLUSH, null, "say");
	}

	public void say(String text) {
		voiceJobs.post(() -> {
			if (voiceReady) {
				speakNow(text);
			} else if (!noVoice) {
				waiting = text;
				waitingSince = SystemClock.uptimeMillis();
			}
		});
	}

	public void hush() {
		voiceJobs.post(() -> {
			waiting = null;
			if (voiceReady) tts.stop();
		});
	}

	// ---- How late the sound is ----

	/**
	 * How long it takes this device, after the game has handed sound over, to be heard: thousandths of a second, or 0 if it
	 * won't say. Android only tells through a method that isn't public, which players of films use for the same reason.
	 */
	public int soundDelay() {
		AudioTrack t = null;
		try {
			int rate = AudioTrack.getNativeOutputSampleRate(android.media.AudioManager.STREAM_MUSIC);
			int size = AudioTrack.getMinBufferSize(rate, AudioFormat.CHANNEL_OUT_STEREO, AudioFormat.ENCODING_PCM_16BIT);
			t = new AudioTrack(new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).build(),
					new AudioFormat.Builder().setSampleRate(rate).setChannelMask(AudioFormat.CHANNEL_OUT_STEREO).setEncoding(AudioFormat.ENCODING_PCM_16BIT).build(),
					size, AudioTrack.MODE_STREAM, 0);
			Integer all = (Integer) AudioTrack.class.getMethod("getLatency").invoke(t);
			int own = t.getBufferSizeInFrames() * 1000 / rate;
			int ms = Math.max(0, Math.min(250, all - own));
			Log.i(TAG, "sound is heard " + ms + " ms after it leaves the game's buffers");
			return ms;
		} catch (Exception e) {
			Log.i(TAG, "this device doesn't say how late its sound is");
			return 0;
		} finally {
			if (t != null) t.release();
		}
	}

	// ---- The remote ----

	// For the siren: when OK was really pressed, how long it was held, and whether this remote tells the truth about that.
	// Every OK is in the log, as it came:  adb logcat -s ED2D

	private volatile long okMade, okHeld;
	private volatile int okRepeats;

	private void watchOk(KeyEvent e) {
		long late = SystemClock.uptimeMillis() - e.getEventTime();
		if (e.getAction() == KeyEvent.ACTION_DOWN && e.getRepeatCount() > 0) {
			okRepeats++;
		} else if (e.getAction() == KeyEvent.ACTION_DOWN) {
			okMade = e.getEventTime();
			okRepeats = 0;
			InputDevice d = e.getDevice();
			Log.i(TAG, "OK down: key " + e.getKeyCode() + " from " + (d == null ? "nowhere" : d.getName()) + ", " + late + " ms on its way to the app");
		} else if (e.getAction() == KeyEvent.ACTION_UP) {
			okHeld = e.getEventTime() - okMade;
			Log.i(TAG, "OK up: held " + okHeld + " ms, " + okRepeats + " repeats" + (e.isCanceled() ? ", called off by Android" : ""));
		}
	}

	/** Thousandths of a second since OK was last pressed */
	public int okAge() {
		return (int) (SystemClock.uptimeMillis() - okMade);
	}

	/** How long it was held, last time */
	public int okHeld() {
		return (int) okHeld;
	}

	/** How often the key repeated meanwhile. The game never sees those */
	public int okRepeats() {
		return okRepeats;
	}

	/**
	 * Godot handles a normal remote and a controller by itself. Two things need help:
	 * - A remote that also calls itself a gamepad: Godot would take its keys for controller buttons, and has none for
	 *   OK. So OK, Enter and Back always go in as plain keys, and so do the arrows from anything without a stick.
	 * - Holding OK or Back repeats. One press should do one thing: otherwise holding Back would go to the title and
	 *   then straight out of the game.
	 */
	@Override
	public boolean dispatchKeyEvent(KeyEvent e) {
		// still getting ready: Back puts it away as usual, and nothing else does anything
		if (cover != null) {
			if (e.getKeyCode() == KeyEvent.KEYCODE_BACK && e.getAction() == KeyEvent.ACTION_UP) moveTaskToBack(true);
			return true;
		}
		switch (e.getKeyCode()) {
			case KeyEvent.KEYCODE_DPAD_CENTER:
			case KeyEvent.KEYCODE_ENTER:
			case KeyEvent.KEYCODE_NUMPAD_ENTER:
			case KeyEvent.KEYCODE_BUTTON_A:
			case KeyEvent.KEYCODE_BUTTON_B:
			case KeyEvent.KEYCODE_BUTTON_START:
			case KeyEvent.KEYCODE_SPACE:
				watchOk(e);
		}
		boolean plain = false;
		switch (e.getKeyCode()) {
			case KeyEvent.KEYCODE_DPAD_CENTER:
			case KeyEvent.KEYCODE_ENTER:
			case KeyEvent.KEYCODE_NUMPAD_ENTER:
			case KeyEvent.KEYCODE_BACK:
				if (e.getAction() == KeyEvent.ACTION_DOWN && e.getRepeatCount() > 0) return true;
				plain = true;
				break;
			case KeyEvent.KEYCODE_DPAD_LEFT:
			case KeyEvent.KEYCODE_DPAD_RIGHT:
			case KeyEvent.KEYCODE_DPAD_UP:
			case KeyEvent.KEYCODE_DPAD_DOWN:
				InputDevice d = e.getDevice();
				plain = d == null || !d.supportsSource(InputDevice.SOURCE_JOYSTICK);
				break;
		}
		if (plain && e.getSource() != InputDevice.SOURCE_KEYBOARD) {
			e = new KeyEvent(e.getDownTime(), e.getEventTime(), e.getAction(), e.getKeyCode(), e.getRepeatCount(),
					e.getMetaState(), e.getDeviceId(), e.getScanCode(), e.getFlags(), InputDevice.SOURCE_KEYBOARD);
		}
		return super.dispatchKeyEvent(e);
	}
}
