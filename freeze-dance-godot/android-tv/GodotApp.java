package com.godot.game;

import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.pm.ResolveInfo;
import android.content.res.Configuration;
import android.database.Cursor;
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
import android.media.MediaPlayer;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.SystemClock;
import android.provider.OpenableColumns;
import android.provider.Settings;
import android.speech.tts.TextToSpeech;
import android.speech.tts.UtteranceProgressListener;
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

import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.MissingResourceException;
import java.util.Set;
import java.util.concurrent.ConcurrentLinkedQueue;

/**
 * The Android side of the game. It replaces the GodotApp.java in Godot's Android template (build.sh puts it there),
 * and adds what a TV needs: a splash that moves, speech, the remote's keys, and the picture quality from the launch
 * command. It also lets the family choose their own songs, and plays them. The same app runs on phones and tablets.
 */
public class GodotApp extends GodotActivity {
	private static final String TAG = "FD3D";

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
		if (!isTv()) listen();
	}

	@Override
	public void onGodotMainLoopStarted() {
		super.onGodotMainLoopStarted();
		runOnUiThread(updateWindowAppearance);
	}

	@Override
	public void onPause() {
		hush();
		songPause();
		if (!isTv()) ((AudioManager) getSystemService(AUDIO_SERVICE)).abandonAudioFocus(focus);
		super.onPause();
	}

	@Override
	public void onDestroy() {
		voiceJobs.post(() -> {
			if (tts != null) tts.shutdown();
			if (song != null) song.release();
			song = null;
			voiceThread.quitSafely();
		});
		super.onDestroy();
	}

	/** A TV, rather than a phone or a tablet */
	public boolean isTv() {
		return (getResources().getConfiguration().uiMode & Configuration.UI_MODE_TYPE_MASK) == Configuration.UI_MODE_TYPE_TELEVISION
				|| getPackageManager().hasSystemFeature(PackageManager.FEATURE_LEANBACK);
	}

	// ---- Calls ----
	// A call may ring over the game without putting it away. Android says so by taking the loudspeaker ("audio focus") from it.
	// Only on phones and tablets: the TV has no calls, and is left as it was.

	private volatile boolean interrupted = false;

	private final AudioManager.OnAudioFocusChangeListener focus = change -> {
		if (change == AudioManager.AUDIOFOCUS_GAIN) interrupted = false;
		else if (change == AudioManager.AUDIOFOCUS_LOSS) interrupted = true;
		else if (change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT) {
			// a speech engine may take it for a moment to say the game's own lines
			boolean call = ((AudioManager) getSystemService(AUDIO_SERVICE)).getMode() != AudioManager.MODE_NORMAL;
			if (call || !(this.talking || this.making)) interrupted = true;
		}                                // and a beep that only wants the music lower is Android's own affair
	};

	/** Has something else got the loudspeaker? */
	public boolean interrupted() {
		return interrupted;
	}

	/** Ask for the loudspeaker. Android says no during a call */
	public boolean listen() {
		int got = ((AudioManager) getSystemService(AUDIO_SERVICE)).requestAudioFocus(focus, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN);
		interrupted = got != AudioManager.AUDIOFOCUS_REQUEST_GRANTED;
		return !interrupted;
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
			getWindow().setBackgroundDrawable(new ColorDrawable(0xff1b3f63));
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
	private String voiceName = "default";
	private String waiting;          // asked for before the voice was ready
	private long waitingSince;

	private void startVoice() {
		voiceThread.start();
		voiceJobs = new Handler(voiceThread.getLooper());
		voiceJobs.post(() -> tts = new TextToSpeech(getApplicationContext(), status -> voiceJobs.post(() -> {
			if (status != TextToSpeech.SUCCESS) {
				Log.w(TAG, "no speech on this device");
				noVoice = true;
				talking = false;
				return;
			}
			pickVoice();
			tts.setOnUtteranceProgressListener(new UtteranceProgressListener() {
				@Override public void onStart(String id) {}
				@Override public void onDone(String id) { ended(id, true); }
				@Override public void onError(String id) { ended(id, false); }
				@Override public void onStop(String id, boolean interrupted) { ended(id, false); }
			});
			voiceReady = true;
			if (waiting != null && SystemClock.uptimeMillis() - waitingSince < 3000) speakNow(waiting);
			else talking = false;
			waiting = null;
			prepareNext();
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
				int s = v.getQuality() * 10 + (v.getLocale().getCountry().startsWith("US") ? 1 : 0);
				if (s > score) {
					score = s;
					best = v;
				}
			}
			if (best != null) {
				tts.setVoice(best);
				voiceName = best.getName();
			} else {
				useDefault(all);
			}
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

	private int said = 0;                        // the number of the latest line, and whether it's still to be heard
	private volatile boolean talking = false;

	private void speakNow(String text) {
		if (tts.speak(text, TextToSpeech.QUEUE_FLUSH, null, String.valueOf(said)) != TextToSpeech.SUCCESS) talking = false;
	}

	/** Whether a line has been asked for and hasn't ended yet */
	public boolean talking() {
		return talking;
	}

	private void ended(String id, boolean well) {
		voiceJobs.post(() -> {
			if (id.equals("file")) fileEnded(well);
			else if (String.valueOf(said).equals(id)) talking = false;
		});
	}

	public void say(String text) {
		talking = true;
		voiceJobs.post(() -> {
			said++;
			talking = true;
			if (noVoice) {
				talking = false;
			} else if (voiceReady) {
				speakNow(text);
			} else {
				waiting = text;
				waitingSince = SystemClock.uptimeMillis();
			}
		});
	}

	public void hush() {
		voiceJobs.post(() -> {
			waiting = null;
			said++;
			talking = false;
			if (voiceReady) tts.stop();
		});
	}

	// Some lines can't wait for the voice to get going, such as "Freeze!". It says those into files, one at a time and
	// only while it has nothing else to do, and the game plays the files. They're kept for next time.

	private final List<String> toPrepare = new ArrayList<>();
	private final ConcurrentLinkedQueue<String> prepared = new ConcurrentLinkedQueue<>();
	private volatile boolean making = false;
	private int failures = 0;

	/** Lines to say into files, one to a line, the most urgent first */
	public void prepare(String lines) {
		voiceJobs.post(() -> {
			for (String l : lines.split("\n")) if (!l.isEmpty()) toPrepare.add(l);
			prepareNext();
		});
	}

	/** The next line that's ready and its file, with a tab between, or "" */
	public String prepared() {
		String s = prepared.poll();
		return s == null ? "" : s;
	}

	private File fileFor(String line) {
		File dir = new File(getCacheDir(), "said-" + voiceName.replaceAll("[^A-Za-z0-9_-]", "_"));
		dir.mkdirs();
		return new File(dir, line.toLowerCase(Locale.ROOT).replaceAll("[^a-z0-9]+", "_") + ".wav");
	}

	private void prepareNext() {
		if (!voiceReady || making) return;
		while (!toPrepare.isEmpty() && fileFor(toPrepare.get(0)).length() > 2000) {
			String l = toPrepare.remove(0);
			prepared.add(l + "\t" + fileFor(l).getPath());
		}
		if (toPrepare.isEmpty() || failures > 40) return;
		if (talking) {
			voiceJobs.postDelayed(this::prepareNext, 500);
			return;
		}
		making = true;
		File part = new File(getCacheDir(), "saying.wav");
		if (tts.synthesizeToFile(toPrepare.get(0), new Bundle(), part, "file") != TextToSpeech.SUCCESS) fileEnded(false);
	}

	private void fileEnded(boolean well) {
		if (!making) return;
		making = false;
		File part = new File(getCacheDir(), "saying.wav");
		if (well && !toPrepare.isEmpty() && part.length() > 2000) part.renameTo(fileFor(toPrepare.get(0)));
		else failures++;                 // most likely somebody pressed something and a line took its place: try again
		voiceJobs.postDelayed(this::prepareNext, well ? 60 : 700);
	}

	// ---- Sound and movement ----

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

	/** Has somebody turned animations off in the settings? */
	public boolean calm() {
		return Settings.Global.getFloat(getContentResolver(), Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f;
	}

	// ---- Our music ----
	// The device's own file picker chooses the songs, and copies of them go in the game's own folder, where only the game
	// can see them. It needs no permission for that. Many TVs have no picker, or only a stand-in that says so.

	private static final int PICK = 7301;
	private volatile int pickState = 0;          // 0 nothing chosen, 1 choosing, 2 there are new songs, 3 none could be read, 4 copying
	private Boolean picker;

	private Intent pickIntent() {
		return new Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("audio/*")
				.putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true);
	}

	public boolean canPick() {
		if (picker == null) {
			ResolveInfo r = getPackageManager().resolveActivity(pickIntent(), 0);
			picker = r != null && r.activityInfo != null && !r.activityInfo.packageName.contains("frameworkpackagestubs");
			Log.i(TAG, "file picker: " + (r == null || r.activityInfo == null ? "none" : r.activityInfo.packageName));
		}
		return picker;
	}

	public void pick() {
		pickState = 1;
		runOnUiThread(() -> {
			try {
				startActivityForResult(pickIntent(), PICK);
			} catch (RuntimeException e) {
				Log.w(TAG, "no file picker after all", e);
				pickState = 0;
			}
		});
	}

	public int pickState() {
		return pickState;
	}

	@Override
	public void onActivityResult(int request, int result, Intent data) {
		super.onActivityResult(request, result, data);
		if (request != PICK) return;
		List<Uri> chosen = new ArrayList<>();
		if (result == RESULT_OK && data != null) {
			if (data.getClipData() != null) for (int i = 0; i < data.getClipData().getItemCount(); i++) chosen.add(data.getClipData().getItemAt(i).getUri());
			else if (data.getData() != null) chosen.add(data.getData());
		}
		if (chosen.isEmpty()) {
			pickState = 0;
			return;
		}
		pickState = 4;
		new Thread(() -> pickState = copy(chosen) ? 2 : 3, "copy").start();
	}

	/** New songs take the place of the old ones, once they're safely here */
	private boolean copy(List<Uri> chosen) {
		File dir = new File(getFilesDir(), "songs"), fresh = new File(getFilesDir(), "songs-new");
		empty(fresh);
		fresh.mkdirs();
		int n = 0;
		for (Uri u : chosen) {
			File to = new File(fresh, String.format(Locale.ROOT, "%03d%s", n, ending(u)));
			try (InputStream in = getContentResolver().openInputStream(u); OutputStream out = new FileOutputStream(to)) {
				byte[] b = new byte[65536];
				long total = 0;
				for (int k; (k = in.read(b)) > 0; total += k) {
					if (fresh.getUsableSpace() < 200L << 20) throw new java.io.IOException("nearly full");
					out.write(b, 0, k);
				}
				if (total > 1000) n++;
				else to.delete();
			} catch (Exception e) {
				Log.w(TAG, "a song couldn't be copied: " + e.getClass().getSimpleName());
				to.delete();
			}
		}
		if (n == 0) {
			empty(fresh);
			return false;
		}
		songForget();
		empty(dir);
		return fresh.renameTo(dir);
	}

	private String ending(Uri u) {
		try (Cursor c = getContentResolver().query(u, new String[]{OpenableColumns.DISPLAY_NAME}, null, null, null)) {
			if (c != null && c.moveToFirst() && c.getString(0) != null) {
				String name = c.getString(0);
				int dot = name.lastIndexOf('.');
				if (dot >= 0 && name.length() - dot <= 6) return name.substring(dot).replaceAll("[^A-Za-z0-9.]", "").toLowerCase(Locale.ROOT);
			}
		} catch (RuntimeException e) {
			Log.w(TAG, "a song without a name");
		}
		return ".audio";
	}

	private static void empty(File dir) {
		File[] all = dir.listFiles();
		if (all != null) for (File f : all) f.delete();
		dir.delete();
	}

	// Android plays them, as it knows more kinds of file than Godot does

	private MediaPlayer song;
	private String songPath = "";
	private boolean songReady, songWanted;
	private float songLoud = 1f;
	private volatile int songState = 0;          // 1 it has ended, 2 it won't play

	public void songPlay(String path, double loud) {
		voiceJobs.post(() -> {
			songState = 0;
			songLoud = (float) loud;
			songWanted = true;
			if (song != null && path.equals(songPath)) {
				if (songReady) {
					song.setVolume(songLoud, songLoud);
					song.start();
				}
				return;
			}
			if (song != null) song.release();
			songPath = path;
			songReady = false;
			final MediaPlayer m = song = new MediaPlayer();
			m.setAudioAttributes(new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build());
			m.setOnPreparedListener(p -> {
				if (p != song) return;
				songReady = true;
				p.setVolume(songLoud, songLoud);
				if (songWanted) p.start();
			});
			m.setOnCompletionListener(p -> {
				if (p != song || songState == 2) return;
				songPath = "";
				songState = 1;
			});
			m.setOnErrorListener((p, a, b) -> {
				if (p == song) {
					songPath = "";
					songState = 2;
				}
				return true;
			});
			try {
				m.setDataSource(path);
				m.prepareAsync();
			} catch (Exception e) {
				songPath = "";
				songState = 2;
			}
		});
	}

	public void songPause() {
		voiceJobs.post(() -> {
			songWanted = false;
			if (song != null && songReady && song.isPlaying()) song.pause();
		});
	}

	public void songVolume(double loud) {
		voiceJobs.post(() -> {
			songLoud = (float) loud;
			if (song != null && songReady) song.setVolume(songLoud, songLoud);
		});
	}

	private void songForget() {
		voiceJobs.post(() -> {
			if (song != null) song.release();
			song = null;
			songPath = "";
			songReady = false;
		});
	}

	/** 1: the song has ended, 2: it won't play. Told once */
	public int songState() {
		int s = songState;
		songState = 0;
		return s;
	}

	// ---- The remote ----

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
