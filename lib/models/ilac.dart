import 'package:flutter/material.dart';

/// Günlük hayatta kullanılan ilaç türleri.
/// Her türün büyük bir resmi (emoji), sesli okunacak adı ve doz birimi var.
enum IlacTuru {
  hap('Hap', '💊', 'tablet', 'hap'),
  kapsul('Kapsül', '💊', 'kapsül', 'kapsül'),
  surup('Şurup', '🧴', 'ölçek', 'şurup'),
  damla('Damla', '💧', 'damla', 'damla'),
  igne('İğne', '💉', 'iğne', 'iğne'),
  insulin('İnsülin', '💉', 'ünite', 'insülin'),
  sprey('Sprey / Fısfıs', '🌬️', 'puf', 'sprey'),
  krem('Krem / Merhem', '🧴', 'kez', 'krem'),
  sase('Saşe / Toz', '🥄', 'paket', 'saşe'),
  efervesan('Efervesan (suda eriyen)', '🥤', 'tablet', 'suda eriyen tablet'),
  fitil('Fitil', '⚪', 'adet', 'fitil'),
  bant('Bant / Yama', '🩹', 'adet', 'bant');

  final String ad; // ekranda görünen
  final String resim; // büyük simge
  final String birim; // "1 tablet", "5 ölçek"
  final String sesliAd; // sesli anonsta söylenen

  const IlacTuru(this.ad, this.resim, this.birim, this.sesliAd);
}

/// Aç / tok karnına bilgisi (okuma bilmeyenler için simgeli ve sesli).
enum AclikDurumu {
  farketmez('Fark etmez', '🍽️', ''),
  ac('Aç karnına', '⭕', 'aç karnına'),
  tok('Tok karnına', '🍲', 'tok karnına, yemekten sonra');

  final String ad;
  final String resim;
  final String sesli;
  const AclikDurumu(this.ad, this.resim, this.sesli);
}

/// İlaçları ayırt etmek için seçilebilen renkler (hapın / kutunun rengi).
const ilacRenkleri = <Color>[
  Color(0xFFE53935), // kırmızı
  Color(0xFF1E88E5), // mavi
  Color(0xFF43A047), // yeşil
  Color(0xFFFDD835), // sarı
  Color(0xFFFB8C00), // turuncu
  Color(0xFF8E24AA), // mor
  Color(0xFFEC407A), // pembe
  Color(0xFF6D4C41), // kahverengi
  Color(0xFF9E9E9E), // gri / beyaz
];

const ilacRenkAdlari = [
  'kırmızı',
  'mavi',
  'yeşil',
  'sarı',
  'turuncu',
  'mor',
  'pembe',
  'kahverengi',
  'beyaz',
];

/// Bir ilacın bilgilerini tutan model.
class Ilac {
  final int id;
  String ad; // örn: "Tansiyon ilacı"
  IlacTuru tur;
  String miktar; // örn: "1", "yarım", "5"
  List<String> saatler; // "HH:mm" biçiminde, örn: ["08:00", "20:00"]
  AclikDurumu aclik;
  int renk; // ilacRenkleri listesindeki sıra
  int? stok; // kalan adet (takip edilmeyecekse null)
  int dusukStokEsigi; // stok bu sayıya inince uyarı verilir
  String not; // örn: "Bol su ile"
  DateTime olusturma;

  Ilac({
    required this.id,
    required this.ad,
    required this.tur,
    required this.miktar,
    required this.saatler,
    this.aclik = AclikDurumu.farketmez,
    this.renk = 0,
    this.stok,
    this.dusukStokEsigi = 5,
    this.not = '',
    DateTime? olusturma,
  }) : olusturma = olusturma ?? DateTime.now();

  String get dozMetni => '$miktar ${tur.birim}';
  Color get renkDegeri => ilacRenkleri[renk % ilacRenkleri.length];
  String get renkAdi => ilacRenkAdlari[renk % ilacRenkAdlari.length];
  bool get stokAz => stok != null && stok! <= dusukStokEsigi;

  Map<String, dynamic> toJson() => {
        'id': id,
        'ad': ad,
        'tur': tur.name,
        'miktar': miktar,
        'saatler': saatler,
        'aclik': aclik.name,
        'renk': renk,
        'stok': stok,
        'dusukStokEsigi': dusukStokEsigi,
        'not': not,
        'olusturma': olusturma.toIso8601String(),
      };

  factory Ilac.fromJson(Map<String, dynamic> json) => Ilac(
        id: json['id'] as int,
        ad: json['ad'] as String,
        tur: IlacTuru.values.asNameMap()[json['tur']] ?? IlacTuru.hap,
        miktar: json['miktar'] as String? ?? '1',
        saatler: List<String>.from(json['saatler'] as List),
        aclik: AclikDurumu.values.asNameMap()[json['aclik']] ??
            AclikDurumu.farketmez,
        renk: json['renk'] as int? ?? 0,
        stok: json['stok'] as int?,
        dusukStokEsigi: json['dusukStokEsigi'] as int? ?? 5,
        not: json['not'] as String? ?? '',
        olusturma: DateTime.parse(json['olusturma'] as String),
      );
}

enum DozDurumu { alindi, atlandi }

/// Bir dozun alındı / atlandı kaydı.
class DozKaydi {
  final int ilacId;
  final String ilacAdi; // ilaç silinse bile geçmişte adı görünsün
  final String gun; // "yyyy-MM-dd"
  final String saat; // "HH:mm"
  final DozDurumu durum;
  final DateTime kayitZamani;

  DozKaydi({
    required this.ilacId,
    required this.ilacAdi,
    required this.gun,
    required this.saat,
    required this.durum,
    required this.kayitZamani,
  });

  String get anahtar => dozAnahtari(ilacId, gun, saat);

  Map<String, dynamic> toJson() => {
        'ilacId': ilacId,
        'ilacAdi': ilacAdi,
        'gun': gun,
        'saat': saat,
        'durum': durum.name,
        'kayitZamani': kayitZamani.toIso8601String(),
      };

  factory DozKaydi.fromJson(Map<String, dynamic> json) => DozKaydi(
        ilacId: json['ilacId'] as int,
        ilacAdi: json['ilacAdi'] as String? ?? '',
        gun: json['gun'] as String,
        saat: json['saat'] as String,
        durum: DozDurumu.values.byName(json['durum'] as String),
        kayitZamani: DateTime.parse(json['kayitZamani'] as String),
      );
}

String dozAnahtari(int ilacId, String gun, String saat) => '$ilacId|$gun|$saat';

/// Belirli bir günde, belirli bir saatte alınması gereken doz.
class PlanliDoz {
  final Ilac ilac;
  final String saat;
  final DateTime zaman;
  final DozKaydi? kayit;

  PlanliDoz({
    required this.ilac,
    required this.saat,
    required this.zaman,
    this.kayit,
  });

  bool get bekliyor => kayit == null;

  /// Saatinden 30 dakikadan fazla geçmiş ve işaretlenmemiş doz.
  bool gecikti(DateTime simdi) =>
      kayit == null && simdi.isAfter(zaman.add(const Duration(minutes: 30)));
}
