// The test of scripts/check/android-lint.sh: a mistake planted on purpose, of the kind that once closed every touch on an older
// phone. `eventTimeNanos` reads as ours, but is Android 14's own, which hides ours, so the version is never asked for.
// Lint has to report this line on every run. When it does not, it has stopped looking. Not part of any app.
package planted

private val android.view.MotionEvent.eventTimeNanos get() = if (android.os.Build.VERSION.SDK_INT >= 34) getEventTimeNanos() else eventTime * 1_000_000
fun planted(e: android.view.MotionEvent) = e.eventTimeNanos
