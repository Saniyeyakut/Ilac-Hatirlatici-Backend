package com.ilachatirlatici.ilac_hatirlatici

import android.Manifest
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Flutter (Dart) ile Android arasındaki köprü: otomatik aile SMS'i. */
class MainActivity : FlutterActivity() {
    private val kanalAdi = "ilac_hatirlatici/aile"
    private val smsIzinKodu = 4242
    private var bekleyenIzinSonucu: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, kanalAdi)
            .setMethodCallHandler { cagri, sonuc ->
                when (cagri.method) {
                    "kontrolleriKur" -> {
                        val dozlar = cagri.argument<List<String>>("dozlar") ?: emptyList()
                        AileKontrol.kur(applicationContext, dozlar)
                        sonuc.success(true)
                    }
                    "smsIzniVar" -> sonuc.success(smsIzniVar())
                    "smsIzniIste" -> {
                        if (smsIzniVar()) {
                            sonuc.success(true)
                        } else {
                            bekleyenIzinSonucu = sonuc
                            requestPermissions(arrayOf(Manifest.permission.SEND_SMS), smsIzinKodu)
                        }
                    }
                    "denemeSmsi" -> {
                        val tel = cagri.argument<String>("telefon") ?: ""
                        val mesaj = cagri.argument<String>("mesaj") ?: ""
                        sonuc.success(AileKontrol.smsGonder(applicationContext, tel, mesaj))
                    }
                    else -> sonuc.notImplemented()
                }
            }
    }

    private fun smsIzniVar() =
        checkSelfPermission(Manifest.permission.SEND_SMS) == PackageManager.PERMISSION_GRANTED

    override fun onRequestPermissionsResult(
        requestCode: Int, permissions: Array<out String>, grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == smsIzinKodu) {
            bekleyenIzinSonucu?.success(
                grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            )
            bekleyenIzinSonucu = null
        }
    }
}
