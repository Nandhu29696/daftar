package ae.daftar.daftar

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Renewal reminders (D-051) arrive on this channel; the server names it in each message
        // and AndroidManifest.xml makes it the default. Creating it again is a no-op.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                "reminders",
                "Renewal reminders",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply { description = "When a document renewal is coming up" }
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }
}
