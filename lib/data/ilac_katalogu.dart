import '../models/ilac.dart';

/// Hazır ilaç listesindeki bir kayıt.
class KatalogIlaci {
  final String ad;
  final IlacTuru tur;
  final String grup; // ne için kullanıldığı, sade dille
  final AclikDurumu aclik; // yaygın kullanım önerisi (kullanıcı değiştirebilir)

  const KatalogIlaci(this.ad, this.tur, this.grup,
      [this.aclik = AclikDurumu.farketmez]);
}

/// Kullanım alanlarının simgeleri (okuma bilmeyenler için).
const grupSimgeleri = <String, String>{
  'Tansiyon': '🩺',
  'Kalp / Kan sulandırıcı': '❤️',
  'Şeker (Diyabet)': '🩸',
  'Kolesterol': '🫀',
  'Ağrı / Ateş': '🤕',
  'Mide': '🫃',
  'Tiroid': '🦋',
  'Antibiyotik': '🦠',
  'Alerji': '🤧',
  'Solunum / Öksürük': '🫁',
  'Bağırsak': '🚽',
  'Vitamin / Takviye': '🍊',
  'Göz': '👁️',
  'Cilt': '🧴',
};

/// Türkiye'de günlük hayatta sık kullanılan ilaçlar.
///
/// ÖNEMLİ: Bu liste yalnızca adı hızlı seçmek içindir. Doz, saat ve
/// aç/tok bilgisi her zaman doktorun / eczacının söylediği gibi girilmelidir.
const ilacKatalogu = <KatalogIlaci>[
  // Tansiyon
  KatalogIlaci('Beloc Zok', IlacTuru.hap, 'Tansiyon'),
  KatalogIlaci('Concor', IlacTuru.hap, 'Tansiyon'),
  KatalogIlaci('Norvasc', IlacTuru.hap, 'Tansiyon'),
  KatalogIlaci('Diovan', IlacTuru.hap, 'Tansiyon'),
  KatalogIlaci('Co-Diovan', IlacTuru.hap, 'Tansiyon'),
  KatalogIlaci('Micardis', IlacTuru.hap, 'Tansiyon'),
  KatalogIlaci('Delix', IlacTuru.hap, 'Tansiyon'),
  KatalogIlaci('Lasix (idrar söktürücü)', IlacTuru.hap, 'Tansiyon'),
  KatalogIlaci('Dideral', IlacTuru.hap, 'Tansiyon'),

  // Kalp / Kan sulandırıcı
  KatalogIlaci('Coraspin 100', IlacTuru.hap, 'Kalp / Kan sulandırıcı',
      AclikDurumu.tok),
  KatalogIlaci('Ecopirin', IlacTuru.hap, 'Kalp / Kan sulandırıcı',
      AclikDurumu.tok),
  KatalogIlaci('Plavix', IlacTuru.hap, 'Kalp / Kan sulandırıcı'),
  KatalogIlaci('Coumadin', IlacTuru.hap, 'Kalp / Kan sulandırıcı'),
  KatalogIlaci('Xarelto', IlacTuru.hap, 'Kalp / Kan sulandırıcı',
      AclikDurumu.tok),
  KatalogIlaci('Isordil (dil altı)', IlacTuru.hap, 'Kalp / Kan sulandırıcı'),

  // Şeker
  KatalogIlaci('Glifor', IlacTuru.hap, 'Şeker (Diyabet)', AclikDurumu.tok),
  KatalogIlaci('Glucophage', IlacTuru.hap, 'Şeker (Diyabet)', AclikDurumu.tok),
  KatalogIlaci('Diamicron', IlacTuru.hap, 'Şeker (Diyabet)'),
  KatalogIlaci('Januvia', IlacTuru.hap, 'Şeker (Diyabet)'),
  KatalogIlaci('Lantus', IlacTuru.insulin, 'Şeker (Diyabet)'),
  KatalogIlaci('NovoRapid', IlacTuru.insulin, 'Şeker (Diyabet)'),
  KatalogIlaci('Humalog', IlacTuru.insulin, 'Şeker (Diyabet)'),

  // Kolesterol
  KatalogIlaci('Lipitor', IlacTuru.hap, 'Kolesterol'),
  KatalogIlaci('Ator', IlacTuru.hap, 'Kolesterol'),
  KatalogIlaci('Crestor', IlacTuru.hap, 'Kolesterol'),

  // Ağrı / Ateş
  KatalogIlaci('Parol', IlacTuru.hap, 'Ağrı / Ateş'),
  KatalogIlaci('Majezik', IlacTuru.hap, 'Ağrı / Ateş', AclikDurumu.tok),
  KatalogIlaci('Arveles', IlacTuru.hap, 'Ağrı / Ateş', AclikDurumu.tok),
  KatalogIlaci('Apranax', IlacTuru.hap, 'Ağrı / Ateş', AclikDurumu.tok),
  KatalogIlaci('Nurofen', IlacTuru.hap, 'Ağrı / Ateş', AclikDurumu.tok),
  KatalogIlaci('Aspirin', IlacTuru.hap, 'Ağrı / Ateş', AclikDurumu.tok),
  KatalogIlaci('Calpol', IlacTuru.surup, 'Ağrı / Ateş'),
  KatalogIlaci('Pedifen', IlacTuru.surup, 'Ağrı / Ateş', AclikDurumu.tok),
  KatalogIlaci('Voltaren Jel', IlacTuru.krem, 'Ağrı / Ateş'),
  KatalogIlaci('Dolorex', IlacTuru.igne, 'Ağrı / Ateş'),

  // Mide
  KatalogIlaci('Lansor', IlacTuru.kapsul, 'Mide', AclikDurumu.ac),
  KatalogIlaci('Nexium', IlacTuru.hap, 'Mide', AclikDurumu.ac),
  KatalogIlaci('Pantpas', IlacTuru.hap, 'Mide', AclikDurumu.ac),
  KatalogIlaci('Gaviscon', IlacTuru.surup, 'Mide', AclikDurumu.tok),
  KatalogIlaci('Rennie', IlacTuru.hap, 'Mide'),
  KatalogIlaci('Talcid', IlacTuru.hap, 'Mide'),

  // Tiroid
  KatalogIlaci('Euthyrox', IlacTuru.hap, 'Tiroid', AclikDurumu.ac),
  KatalogIlaci('Levotiron', IlacTuru.hap, 'Tiroid', AclikDurumu.ac),

  // Antibiyotik
  KatalogIlaci('Augmentin', IlacTuru.hap, 'Antibiyotik', AclikDurumu.tok),
  KatalogIlaci('Klamoks', IlacTuru.hap, 'Antibiyotik', AclikDurumu.tok),
  KatalogIlaci('Cipro', IlacTuru.hap, 'Antibiyotik'),
  KatalogIlaci('Augmentin Şurup', IlacTuru.surup, 'Antibiyotik',
      AclikDurumu.tok),

  // Alerji
  KatalogIlaci('Aerius', IlacTuru.hap, 'Alerji'),
  KatalogIlaci('Zyrtec', IlacTuru.hap, 'Alerji'),
  KatalogIlaci('Xyzal', IlacTuru.hap, 'Alerji'),

  // Solunum / Öksürük
  KatalogIlaci('Ventolin', IlacTuru.sprey, 'Solunum / Öksürük'),
  KatalogIlaci('Seretide', IlacTuru.sprey, 'Solunum / Öksürük'),
  KatalogIlaci('Pulmicort', IlacTuru.sprey, 'Solunum / Öksürük'),
  KatalogIlaci('Asist', IlacTuru.efervesan, 'Solunum / Öksürük'),
  KatalogIlaci('Prospan', IlacTuru.surup, 'Solunum / Öksürük'),
  KatalogIlaci('Sinecod', IlacTuru.surup, 'Solunum / Öksürük'),

  // Bağırsak
  KatalogIlaci('Duphalac', IlacTuru.surup, 'Bağırsak'),
  KatalogIlaci('Forlax', IlacTuru.sase, 'Bağırsak'),
  KatalogIlaci('Ercefuryl', IlacTuru.kapsul, 'Bağırsak'),
  KatalogIlaci('Gliserin Fitil', IlacTuru.fitil, 'Bağırsak'),

  // Vitamin / Takviye
  KatalogIlaci('Devit-3', IlacTuru.damla, 'Vitamin / Takviye'),
  KatalogIlaci('Bemiks', IlacTuru.hap, 'Vitamin / Takviye', AclikDurumu.tok),
  KatalogIlaci('Ferro Sanol', IlacTuru.kapsul, 'Vitamin / Takviye',
      AclikDurumu.ac),
  KatalogIlaci('Calcimax D3', IlacTuru.efervesan, 'Vitamin / Takviye'),
  KatalogIlaci('Supradyn', IlacTuru.efervesan, 'Vitamin / Takviye'),
  KatalogIlaci('Benexol B12', IlacTuru.hap, 'Vitamin / Takviye'),

  // Göz
  KatalogIlaci('Systane', IlacTuru.damla, 'Göz'),
  KatalogIlaci('Tears Naturale', IlacTuru.damla, 'Göz'),
  KatalogIlaci('Xalatan (göz tansiyonu)', IlacTuru.damla, 'Göz'),

  // Cilt
  KatalogIlaci('Bepanthen', IlacTuru.krem, 'Cilt'),
  KatalogIlaci('Fucidin', IlacTuru.krem, 'Cilt'),
  KatalogIlaci('Madecassol', IlacTuru.krem, 'Cilt'),
  KatalogIlaci('Nikotin Bandı', IlacTuru.bant, 'Cilt'),
];
