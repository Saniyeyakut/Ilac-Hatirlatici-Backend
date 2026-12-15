package com.ilachatirlatici.ilac_hatirlatici

import android.Manifest
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.telephony.SmsManager
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

/**
 * OTOMATİK AİLE BİLDİRİMİ
 *
 * Her ilaç saatinden [BEKLEME_DK] dakika sonra Android bir alarm çalıştırır.
 * Alarm, Flutter uygulamasının kaydettiği verilere bakar; doz "alındı"
 * olarak işaretlenmemişse aileden kişiye kendiliğinden SMS gönderir.
 * Uygulama kapalı olsa da, telefon yeniden başlatılsa da çalışır.
 */
object AileKontrol {
    const val BEKLEME_DK = 30
    const val EYLEM = "com.ilachatirlatici.AILE_KONTROL"
    private const val ETIKET = "AileKontrol"
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    private const val KENDI_PREFS = "aile_kontrol"
    private const val LISTE = "planli_dozlar"

    /** Dozlar "ilacId|HH:mm" biçiminde gelir. Eski alarmlar silinip yenileri kurulur. */
    fun kur(ctx: Context, dozlar: List<String>) {
        iptalEt(ctx)
        ctx.getSharedPreferences(KENDI_PREFS, Context.MODE_PRIVATE)
            .edit().putStringSet(LISTE, dozlar.toSet()).apply()
        dozlar.forEach { planla(ctx, it) }
    }

    /** Telefon yeniden başlayınca kayıtlı listeden alarmları tekrar kurar. */
    fun yenidenKur(ctx: Context) {
        val liste = ctx.getSharedPreferences(KENDI_PREFS, Context.MODE_PRIVATE)
            .getStringSet(LISTE, emptySet()) ?: emptySet()
        liste.forEach { planla(ctx, it) }
    }

    private fun iptalEt(ctx: Context) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val liste = ctx.getSharedPreferences(KENDI_PREFS, Context.MODE_PRIVATE)
            .getStringSet(LISTE, emptySet()) ?: emptySet()
        liste.forEach { am.cancel(bekleyenNiyet(ctx, it)) }
    }

    private fun bekleyenNiyet(ctx: Context, doz: String): PendingIntent {
        val niyet = Intent(ctx, AileKontrolAlici::class.java)
            .setAction(EYLEM)
            .putExtra("doz", doz)
        return PendingIntent.getBroadcast(
            ctx, doz.hashCode(), niyet,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    /** Dozun saatinden 30 dk sonrasına (geçtiyse yarına) alarm kurar. */
    fun planla(ctx: Context, doz: String) {
        val saat = doz.substringAfter('|')
        val (sa, dk) = saat.split(':').map { it.toInt() }
        val zaman = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, sa)
            set(Calendar.MINUTE, dk)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            add(Calendar.MINUTE, BEKLEME_DK)
            if (timeInMillis <= System.currentTimeMillis()) add(Calendar.DAY_OF_MONTH, 1)
        }
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pi = bekleyenNiyet(ctx, doz)
        val tamZamanli = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
        if (tamZamanli) {
            am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, zaman.timeInMillis, pi)
        } else {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, zaman.timeInMillis, pi)
        }
    }

    /** Alarm çaldı: doz alınmadıysa SMS gönder. */
    fun kontrolEt(ctx: Context, doz: String) {
        val ilacId = doz.substringBefore('|').toIntOrNull() ?: return
        val saat = doz.substringAfter('|')

        // Dozun ait olduğu gün (alarm saatten 30 dk sonra çalar).
        val dozAni = Calendar.getInstance().apply { add(Calendar.MINUTE, -BEKLEME_DK - 1) }
        val gun = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(dozAni.time)

        val prefs = ctx.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        val ayarlar = prefs.getString("flutter.ayarlar", null)?.let { JSONObject(it) } ?: return
        val telefon = ayarlar.optString("aileTelefon").replace(" ", "")
        if (telefon.isEmpty() || !ayarlar.optBoolean("aileOtomatikSms", true)) return

        // İlaç hâlâ var mı, bu saat hâlâ listesinde mi, o gün eklenmiş miydi?
        val ilaclar = JSONArray(prefs.getString("flutter.ilaclar", "[]"))
        var ilac: JSONObject? = null
        for (i in 0 until ilaclar.length()) {
            val o = ilaclar.getJSONObject(i)
            if (o.getInt("id") == ilacId) ilac = o
        }
        if (ilac == null) return
        val saatler = ilac.getJSONArray("saatler")
        if ((0 until saatler.length()).none { saatler.getString(it) == saat }) return
        if (ilac.getString("olusturma").take(16) > "${gun}T$saat") return

        // Doz kaydı var mı?
        var durum: String? = null
        val kayitlar = JSONArray(prefs.getString("flutter.doz_kayitlari", "[]"))
        for (i in 0 until kayitlar.length()) {
            val k = kayitlar.getJSONObject(i)
            if (k.getInt("ilacId") == ilacId && k.getString("gun") == gun && k.getString("saat") == saat) {
                durum = k.getString("durum")
            }
        }
        if (durum == "alindi") return

        val isim = ayarlar.optString("kullaniciAdi").ifBlank { "Yakınınız" }
        val aileAdi = ayarlar.optString("aileAdi")
        val ilacAdi = ilac.getString("ad")
        val neOldu = if (durum == "atlandi") "almayıp atladı" else "henüz almadı"
        val mesaj = "Merhaba $aileAdi, $isim saat $saat'te alması gereken " +
            "$ilacAdi ilacını $neOldu. Lütfen arayıp kontrol eder misiniz? (İlaç Hatırlatıcı)"
        smsGonder(ctx, telefon, mesaj)
    }

    fun smsGonder(ctx: Context, telefon: String, mesaj: String): Boolean {
        if (ctx.checkSelfPermission(Manifest.permission.SEND_SMS) != PackageManager.PERMISSION_GRANTED) {
            Log.w(ETIKET, "SMS izni yok, mesaj gönderilemedi")
            return false
        }
        return try {
            val sms = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                ctx.getSystemService(SmsManager::class.java)
            } else {
                @Suppress("DEPRECATION") SmsManager.getDefault()
            }
            // Türkçe karakterli uzun mesajlar parçalara bölünür.
            sms.sendMultipartTextMessage(telefon, null, sms.divideMessage(mesaj), null, null)
            true
        } catch (e: Exception) {
            Log.e(ETIKET, "SMS gönderilemedi", e)
            false
        }
    }
}

/** Alarm ve telefon açılışı olaylarını yakalar. */
class AileKontrolAlici : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        when (intent.action) {
            AileKontrol.EYLEM -> {
                val doz = intent.getStringExtra("doz") ?: return
                AileKontrol.planla(ctx, doz) // yarın için tekrar kur
                AileKontrol.kontrolEt(ctx, doz)
            }
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED ->
                AileKontrol.yenidenKur(ctx)
        }
    }
}
