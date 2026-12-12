import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/ilac.dart';
import '../utils/zaman.dart';
import 'aile_servisi.dart';
import 'bildirim_servisi.dart';

/// Uygulamanın tek veri deposu. Ekranlar buna ListenableBuilder ile bağlanır.
final depo = IlacDeposu();

/// Kullanıcı ayarları.
class Ayarlar {
  String kullaniciAdi; // sesli anonsta hitap: "Ayşe Teyze"
  double sesHizi; // 0.3 yavaş – 0.6 hızlı
  bool otomatikSes; // ilaç saati gelince uygulama kendisi konuşsun
  double yaziBoyutu; // 1.0 normal, 1.3 büyük, 1.6 çok büyük
  String aileAdi; // "Kızım Elif"
  String aileTelefon; // "05xx..."
  bool aileyeKacirinca; // doz kaçırılınca uygulama içinde "haber ver" önerisi
  bool aileOtomatikSms; // doz alınmazsa 30 dk sonra otomatik SMS (Android)

  Ayarlar({
    this.kullaniciAdi = '',
    this.sesHizi = 0.42,
    this.otomatikSes = true,
    this.yaziBoyutu = 1.3,
    this.aileAdi = '',
    this.aileTelefon = '',
    this.aileyeKacirinca = true,
    this.aileOtomatikSms = true,
  });

  Ayarlar kopya() => Ayarlar.fromJson(toJson());

  bool get aileVar => aileTelefon.trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
        'kullaniciAdi': kullaniciAdi,
        'sesHizi': sesHizi,
        'otomatikSes': otomatikSes,
        'yaziBoyutu': yaziBoyutu,
        'aileAdi': aileAdi,
        'aileTelefon': aileTelefon,
        'aileyeKacirinca': aileyeKacirinca,
        'aileOtomatikSms': aileOtomatikSms,
      };

  factory Ayarlar.fromJson(Map<String, dynamic> j) => Ayarlar(
        kullaniciAdi: j['kullaniciAdi'] as String? ?? '',
        sesHizi: (j['sesHizi'] as num?)?.toDouble() ?? 0.42,
        otomatikSes: j['otomatikSes'] as bool? ?? true,
        yaziBoyutu: (j['yaziBoyutu'] as num?)?.toDouble() ?? 1.3,
        aileAdi: j['aileAdi'] as String? ?? '',
        aileTelefon: j['aileTelefon'] as String? ?? '',
        aileyeKacirinca: j['aileyeKacirinca'] as bool? ?? true,
        aileOtomatikSms: j['aileOtomatikSms'] as bool? ?? true,
      );
}

/// İlaçları, doz kayıtlarını ve ayarları telefonda (shared_preferences) saklar.
class IlacDeposu extends ChangeNotifier {
  static const _ilacAnahtari = 'ilaclar';
  static const _kayitAnahtari = 'doz_kayitlari';
  static const _sonIdAnahtari = 'son_id';
  static const _ayarAnahtari = 'ayarlar';
  static const _aileHaberAnahtari = 'aileye_haber_verilenler';

  SharedPreferences? _prefs;
  List<Ilac> ilaclar = [];
  final Map<String, DozKaydi> kayitlar = {};
  Ayarlar ayarlar = Ayarlar();

  /// Aileye haber verilmiş doz anahtarları (aynı doz için tekrar sorulmasın).
  final Set<String> aileyeHaberVerilenler = {};
  int _sonId = 0;

  Future<void> yukle() async {
    final p = _prefs = await SharedPreferences.getInstance();
    final ilacJson = p.getString(_ilacAnahtari);
    if (ilacJson != null) {
      ilaclar = (jsonDecode(ilacJson) as List)
          .map((e) => Ilac.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    final kayitJson = p.getString(_kayitAnahtari);
    if (kayitJson != null) {
      for (final e in jsonDecode(kayitJson) as List) {
        final k = DozKaydi.fromJson(e as Map<String, dynamic>);
        kayitlar[k.anahtar] = k;
      }
    }
    final ayarJson = p.getString(_ayarAnahtari);
    if (ayarJson != null) {
      ayarlar = Ayarlar.fromJson(jsonDecode(ayarJson) as Map<String, dynamic>);
    }
    aileyeHaberVerilenler.addAll(p.getStringList(_aileHaberAnahtari) ?? []);
    _sonId = p.getInt(_sonIdAnahtari) ?? 0;
    notifyListeners();
  }

  Future<void> _kaydet() async {
    final p = _prefs;
    if (p == null) return; // testlerde depo yüklenmeden de çalışsın
    await p.setString(
        _ilacAnahtari, jsonEncode(ilaclar.map((e) => e.toJson()).toList()));
    await p.setString(_kayitAnahtari,
        jsonEncode(kayitlar.values.map((e) => e.toJson()).toList()));
    await p.setString(_ayarAnahtari, jsonEncode(ayarlar.toJson()));
    await p.setStringList(_aileHaberAnahtari, aileyeHaberVerilenler.toList());
    await p.setInt(_sonIdAnahtari, _sonId);
  }

  int yeniId() => ++_sonId;

  Ilac? ilacBul(int id) {
    for (final i in ilaclar) {
      if (i.id == id) return i;
    }
    return null;
  }

  // ---------------- Ayarlar ----------------

  Future<void> ayarlariKaydet(Ayarlar yeni) async {
    final isimDegisti = yeni.kullaniciAdi != ayarlar.kullaniciAdi;
    ayarlar = yeni;
    await _kaydet();
    notifyListeners();
    // Bildirim metninde isim geçtiği için isim değişince yeniden kur.
    await AileServisi.otomatikKontrolleriKur();
    if (isimDegisti) {
      await BildirimServisi.tumunuKur(ilaclar, isim: ayarlar.kullaniciAdi);
    }
  }

  // ---------------- İlaç ekleme / güncelleme / silme ----------------

  Future<void> ilacKaydet(Ilac ilac) async {
    final index = ilaclar.indexWhere((e) => e.id == ilac.id);
    if (index == -1) {
      ilaclar.add(ilac);
    } else {
      ilaclar[index] = ilac;
    }
    await _kaydet();
    notifyListeners();
    await BildirimServisi.ilacIcinKur(ilac, isim: ayarlar.kullaniciAdi);
    await AileServisi.otomatikKontrolleriKur();
  }

  Future<void> ilacSil(int id) async {
    ilaclar.removeWhere((e) => e.id == id);
    await _kaydet();
    notifyListeners();
    await BildirimServisi.ilacIcinIptal(id);
    await AileServisi.otomatikKontrolleriKur();
  }

  // ---------------- Dozlar ----------------

  /// Verilen günün tüm dozları, saate göre sıralı.
  /// İlaç eklenmeden önceki günlerde o ilaç gösterilmez.
  List<PlanliDoz> gununDozlari(DateTime gun) {
    final g = gunAnahtari(gun);
    final gunSonu = DateTime(gun.year, gun.month, gun.day, 23, 59, 59);
    final liste = <PlanliDoz>[];
    for (final ilac in ilaclar) {
      if (ilac.olusturma.isAfter(gunSonu)) continue;
      for (final saat in ilac.saatler) {
        liste.add(PlanliDoz(
          ilac: ilac,
          saat: saat,
          zaman: gununSaati(gun, saat),
          kayit: kayitlar[dozAnahtari(ilac.id, g, saat)],
        ));
      }
    }
    liste.sort((a, b) => a.zaman.compareTo(b.zaman));
    return liste;
  }

  PlanliDoz? dozBul(int ilacId, DateTime gun, String saat) {
    for (final d in gununDozlari(gun)) {
      if (d.ilac.id == ilacId && d.saat == saat) return d;
    }
    return null;
  }

  /// Şu andan sonraki ilk bekleyen doz (bugün yoksa yarının ilki).
  PlanliDoz? sonrakiDoz(DateTime simdi) {
    for (final d in gununDozlari(simdi)) {
      if (d.bekliyor && d.zaman.isAfter(simdi)) return d;
    }
    final yarin = gununDozlari(simdi.add(const Duration(days: 1)));
    return yarin.isEmpty ? null : yarin.first;
  }

  Future<void> dozIsaretle(PlanliDoz doz, DozDurumu durum) async {
    final onceki = doz.kayit;
    final ilac = doz.ilac;

    // Stok güncelle: yeni "alındı" ise azalt, "alındı"dan vazgeçildiyse geri ekle.
    if (ilac.stok != null) {
      if (durum == DozDurumu.alindi && onceki?.durum != DozDurumu.alindi) {
        ilac.stok = ilac.stok! > 0 ? ilac.stok! - 1 : 0;
      } else if (durum != DozDurumu.alindi &&
          onceki?.durum == DozDurumu.alindi) {
        ilac.stok = ilac.stok! + 1;
      }
    }

    final kayit = DozKaydi(
      ilacId: ilac.id,
      ilacAdi: ilac.ad,
      gun: gunAnahtari(doz.zaman),
      saat: doz.saat,
      durum: durum,
      kayitZamani: DateTime.now(),
    );
    kayitlar[kayit.anahtar] = kayit;
    await _kaydet();
    notifyListeners();

    if (durum == DozDurumu.alindi && ilac.stokAz) {
      await BildirimServisi.stokUyarisi(ilac);
    }
  }

  Future<void> dozGeriAl(PlanliDoz doz) async {
    final onceki = doz.kayit;
    if (onceki == null) return;
    if (onceki.durum == DozDurumu.alindi && doz.ilac.stok != null) {
      doz.ilac.stok = doz.ilac.stok! + 1;
    }
    kayitlar.remove(onceki.anahtar);
    await _kaydet();
    notifyListeners();
  }

  // ---------------- Aile bildirimi ----------------

  /// Bugün kaçırılmış (30 dk geçmiş) ve aileye henüz haber verilmemiş dozlar.
  List<PlanliDoz> aileyeBildirilecekler(DateTime simdi) {
    if (!ayarlar.aileVar || !ayarlar.aileyeKacirinca) return [];
    // Otomatik SMS çalışıyorsa ayrıca sormaya gerek yok.
    if (ayarlar.aileOtomatikSms && AileServisi.smsIzni) return [];
    return gununDozlari(simdi)
        .where((d) =>
            d.gecikti(simdi) &&
            !aileyeHaberVerilenler
                .contains(dozAnahtari(d.ilac.id, gunAnahtari(d.zaman), d.saat)))
        .toList();
  }

  Future<void> aileyeHaberVerildi(List<PlanliDoz> dozlar) async {
    for (final d in dozlar) {
      aileyeHaberVerilenler
          .add(dozAnahtari(d.ilac.id, gunAnahtari(d.zaman), d.saat));
    }
    await _kaydet();
    notifyListeners();
  }

  // ---------------- İstatistik ----------------

  /// Tek bir günün uyum özeti (yalnızca zamanı gelmiş dozlar sayılır).
  UyumOzeti gunUyumu(DateTime gun, DateTime simdi, {int? ilacId}) {
    var planlanan = 0, alinan = 0, atlanan = 0;
    for (final d in gununDozlari(gun)) {
      if (ilacId != null && d.ilac.id != ilacId) continue;
      if (d.zaman.isAfter(simdi) && d.kayit == null) continue; // henüz zamanı yok
      planlanan++;
      if (d.kayit?.durum == DozDurumu.alindi) alinan++;
      if (d.kayit?.durum == DozDurumu.atlandi) atlanan++;
    }
    return UyumOzeti(planlanan: planlanan, alinan: alinan, atlanan: atlanan);
  }

  /// Son [gunSayisi] günün toplam uyumu.
  UyumOzeti uyum(DateTime simdi, {int gunSayisi = 7, int? ilacId}) {
    var toplam = const UyumOzeti(planlanan: 0, alinan: 0, atlanan: 0);
    for (var i = 0; i < gunSayisi; i++) {
      toplam = toplam +
          gunUyumu(simdi.subtract(Duration(days: i)), simdi, ilacId: ilacId);
    }
    return toplam;
  }

  /// Üst üste her dozun alındığı gün sayısı (bugün tamamlanmadıysa dünden sayar).
  int seri(DateTime simdi) {
    var seri = 0;
    for (var i = 0; i < 365; i++) {
      final u = gunUyumu(simdi.subtract(Duration(days: i)), simdi);
      if (u.planlanan == 0) {
        if (i == 0) continue;
        break;
      }
      if (u.alinan == u.planlanan) {
        seri++;
      } else if (i != 0) {
        break;
      }
    }
    return seri;
  }
}

class UyumOzeti {
  final int planlanan, alinan, atlanan;
  const UyumOzeti(
      {required this.planlanan, required this.alinan, required this.atlanan});

  int get kacirilan => planlanan - alinan - atlanan;
  double get oran => planlanan == 0 ? 0 : alinan / planlanan;
  int get yuzde => (oran * 100).round();

  UyumOzeti operator +(UyumOzeti o) => UyumOzeti(
      planlanan: planlanan + o.planlanan,
      alinan: alinan + o.alinan,
      atlanan: atlanan + o.atlanan);
}
