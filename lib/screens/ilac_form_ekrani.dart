import 'package:flutter/material.dart';

import '../data/ilac_katalogu.dart';
import '../models/ilac.dart';
import '../services/bildirim_servisi.dart';
import '../services/depo.dart';
import '../services/ocr_servisi.dart';
import '../services/ses_servisi.dart';
import '../tema.dart';
import '../utils/zaman.dart';
import 'ilac_sec_ekrani.dart';

/// İlaç ekleme / düzenleme formu. Büyük, resimli seçimlerle doldurulur.
class IlacFormEkrani extends StatefulWidget {
  final Ilac? ilac; // null ise yeni ilaç
  const IlacFormEkrani({super.key, this.ilac});

  @override
  State<IlacFormEkrani> createState() => _IlacFormEkraniState();
}

class _IlacFormEkraniState extends State<IlacFormEkrani> {
  /// "Günde kaç kez?" seçilince önerilen saatler (sonra değiştirilebilir).
  static const _hazirSaatler = {
    1: ['09:00'],
    2: ['09:00', '21:00'],
    3: ['08:00', '14:00', '20:00'],
    4: ['08:00', '12:00', '16:00', '20:00'],
  };
  static const _miktarlar = ['yarım', '1', '2', '3', '5', '10'];

  final _adKontrol = TextEditingController();
  final _miktarKontrol = TextEditingController(text: '1');
  final _stokKontrol = TextEditingController();
  final _esikKontrol = TextEditingController(text: '5');
  final _notKontrol = TextEditingController();

  IlacTuru _tur = IlacTuru.hap;
  AclikDurumu _aclik = AclikDurumu.farketmez;
  int _renk = 0;
  List<String> _saatler = ['09:00'];
  bool _stokTakip = false;
  String? _hata;

  bool get _yeni => widget.ilac == null;

  @override
  void initState() {
    super.initState();
    final i = widget.ilac;
    if (i != null) {
      _adKontrol.text = i.ad;
      _miktarKontrol.text = i.miktar;
      _tur = i.tur;
      _aclik = i.aclik;
      _renk = i.renk;
      _saatler = List.of(i.saatler);
      _stokTakip = i.stok != null;
      _stokKontrol.text = i.stok?.toString() ?? '';
      _esikKontrol.text = i.dusukStokEsigi.toString();
      _notKontrol.text = i.not;
    } else {
      _renk = depo.ilaclar.length % ilacRenkleri.length; // her ilaca farklı renk
    }
  }

  @override
  void dispose() {
    for (final k in [
      _adKontrol,
      _miktarKontrol,
      _stokKontrol,
      _esikKontrol,
      _notKontrol
    ]) {
      k.dispose();
    }
    super.dispose();
  }

  Future<void> _listedenSec() async {
    final secilen = await Navigator.of(context).push<KatalogIlaci>(
      MaterialPageRoute(builder: (_) => const IlacSecEkrani()),
    );
    if (secilen == null) return;
    setState(() {
      _adKontrol.text = secilen.ad;
      _tur = secilen.tur;
      _aclik = secilen.aclik;
      _hata = null;
    });
  }

  /// Kutunun fotoğrafını çekip üzerindeki yazıdan ilacı bulur (OCR).
  Future<void> _fotograftanOku({bool kamera = true}) async {
    OcrSonucu? sonuc;
    try {
      sonuc = await OcrServisi.fotograftanOku(kamera: kamera);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Fotoğraf okunamadı. Tekrar deneyin. ($e)')));
      return;
    }
    if (sonuc == null || !mounted) return; // vazgeçildi

    if (!sonuc.bulundu) {
      await SesServisi.konus(
          'Kutunun üzerindeki yazı okunamadı. Daha yakından ve aydınlık yerde tekrar çekin.');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Yazı okunamadı. Kutuyu yakından, aydınlık yerde çekin.')));
      return;
    }

    final s = sonuc;
    setState(() {
      _adKontrol.text = s.onerilenAd;
      if (s.tur != null) _tur = s.tur!;
      if (s.katalogIlaci != null) _aclik = s.katalogIlaci!.aclik;
      _hata = null;
    });
    await SesServisi.konus(s.katalogIlaci != null
        ? '${s.onerilenAd} bulundu. ${s.tur?.sesliAd ?? ''}'
        : 'Kutuda ${s.onerilenAd} yazıyor. Doğruysa devam edin, değilse adı düzeltin.');
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.katalogIlaci != null
            ? '✅ ${s.onerilenAd} bulundu'
            : '📷 Okunan ad: ${s.onerilenAd}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                s.katalogIlaci != null
                    ? 'Tür: ${s.tur?.ad ?? '-'}\nAdı ve türü forma yazıldı. '
                        'Doz ve saati doktorunuzun söylediği gibi girin.'
                    : 'Hazır listede bulunamadı. Adı kontrol edin, '
                        'yanlışsa düzeltin.',
                style: const TextStyle(fontSize: 17),
              ),
              const SizedBox(height: 12),
              const Text('Kutuda okunan yazı:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              Text(s.hamMetin, style: const TextStyle(color: Renkler.soluk)),
            ],
          ),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(100, 48)),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }

  Future<void> _saatSec(int index) async {
    final secilen = await showTimePicker(
      context: context,
      initialTime: saatCoz(_saatler[index]),
      helpText: 'İlaç saatini seçin',
    );
    if (secilen == null) return;
    setState(() {
      _saatler[index] = saatYaz(secilen);
      _saatler = _saatler.toSet().toList()..sort();
    });
  }

  Future<void> _saatEkle() async {
    final secilen = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 12, minute: 0),
      helpText: 'Yeni saat ekleyin',
    );
    if (secilen == null) return;
    setState(() {
      _saatler = {..._saatler, saatYaz(secilen)}.toList()..sort();
    });
  }

  Future<void> _kaydet() async {
    final ad = _adKontrol.text.trim();
    final miktar = _miktarKontrol.text.trim();
    String? hata;
    if (ad.isEmpty) hata = 'İlacın adını yazın veya listeden seçin.';
    if (miktar.isEmpty) hata ??= 'Her seferinde ne kadar alınacağını girin.';
    if (_saatler.isEmpty) hata ??= 'En az bir saat ekleyin.';
    final stok = int.tryParse(_stokKontrol.text.trim());
    if (_stokTakip && stok == null) hata ??= 'Kalan ilaç sayısını girin.';
    if (hata != null) {
      setState(() => _hata = hata);
      return;
    }

    final eski = widget.ilac;
    final ilac = Ilac(
      id: eski?.id ?? depo.yeniId(),
      ad: ad,
      tur: _tur,
      miktar: miktar,
      saatler: _saatler,
      aclik: _aclik,
      renk: _renk,
      stok: _stokTakip ? stok : null,
      dusukStokEsigi: int.tryParse(_esikKontrol.text.trim()) ?? 5,
      not: _notKontrol.text.trim(),
      olusturma: eski?.olusturma,
    );
    await depo.ilacKaydet(ilac);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${ilac.ad} kaydedildi. Hatırlatmalar kuruldu.')));
    Navigator.pop(context);
  }

  Widget _baslik(String yazi) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 8),
        child: Text(yazi, style: Theme.of(context).textTheme.titleLarge),
      );

  Widget _secimKutusu({
    required bool secili,
    required VoidCallback onTap,
    required String resim,
    required String yazi,
    double genislik = 104,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: genislik,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: secili ? Renkler.ana.withValues(alpha: 0.12) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: secili ? Renkler.ana : Colors.black26,
              width: secili ? 3 : 1),
        ),
        child: Column(
          children: [
            Text(resim, style: const TextStyle(fontSize: 30)),
            const SizedBox(height: 4),
            Text(yazi,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: secili ? FontWeight.bold : FontWeight.normal)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gunlukSayi = _saatler.length;
    return Scaffold(
      appBar: AppBar(title: Text(_yeni ? 'İlaç ekle' : 'İlacı düzenle')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // 1) Ad
            _baslik('1. İlacın adı'),
            FilledButton.icon(
              onPressed: () => _fotograftanOku(),
              icon: const Icon(Icons.photo_camera, size: 30),
              label: const Text('📷 Kutunun fotoğrafını çek'),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _fotograftanOku(kamera: false),
                icon: const Icon(Icons.photo_library),
                label: const Text('Galeriden seç',
                    style: TextStyle(fontSize: 16)),
              ),
            ),
            OutlinedButton.icon(
              onPressed: _listedenSec,
              icon: const Icon(Icons.list_alt, size: 28),
              label: const Text('Listeden seç (Parol, Coraspin…)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _adKontrol,
              style: const TextStyle(fontSize: 20),
              textCapitalization: TextCapitalization.words,
              decoration:
                  const InputDecoration(labelText: 'veya adını kendiniz yazın'),
              onChanged: (_) => setState(() => _hata = null),
            ),

            // 2) Tür
            _baslik('2. Türü'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in IlacTuru.values)
                  _secimKutusu(
                    secili: _tur == t,
                    onTap: () => setState(() => _tur = t),
                    resim: t.resim,
                    yazi: t.ad,
                  ),
              ],
            ),

            // 3) Miktar
            _baslik('3. Her seferinde ne kadar? (${_tur.birim})'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in _miktarlar)
                  ChoiceChip(
                    label: Text('$m ${_tur.birim}',
                        style: const TextStyle(fontSize: 18)),
                    selected: _miktarKontrol.text == m,
                    onSelected: (_) =>
                        setState(() => _miktarKontrol.text = m),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _miktarKontrol,
              style: const TextStyle(fontSize: 20),
              decoration: InputDecoration(
                  labelText: 'Miktar', suffixText: _tur.birim),
              onChanged: (_) => setState(() {}),
            ),

            // 4) Günde kaç kez + saatler
            _baslik('4. Günde kaç kez?'),
            Row(
              children: [
                for (final n in _hazirSaatler.keys)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _secimKutusu(
                        secili: gunlukSayi == n,
                        onTap: () => setState(
                            () => _saatler = List.of(_hazirSaatler[n]!)),
                        resim: '$n',
                        yazi: 'kez',
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Saatlere dokunarak değiştirebilirsiniz:',
                style: TextStyle(fontSize: 16, color: Renkler.soluk)),
            const SizedBox(height: 6),
            for (var i = 0; i < _saatler.length; i++)
              Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  onTap: () => _saatSec(i),
                  leading: Text(GunBolumu.saattenBul(_saatler[i]).resim,
                      style: const TextStyle(fontSize: 30)),
                  title: Text(_saatler[i],
                      style: const TextStyle(
                          fontSize: 26, fontWeight: FontWeight.bold)),
                  subtitle: Text(GunBolumu.saattenBul(_saatler[i]).ad,
                      style: const TextStyle(fontSize: 16)),
                  trailing: _saatler.length > 1
                      ? IconButton(
                          iconSize: 30,
                          tooltip: 'Bu saati sil',
                          onPressed: () =>
                              setState(() => _saatler.removeAt(i)),
                          icon: const Icon(Icons.remove_circle,
                              color: Renkler.gecikti),
                        )
                      : null,
                ),
              ),
            if (_saatler.length < BildirimServisi.enFazlaSaat)
              TextButton.icon(
                onPressed: _saatEkle,
                icon: const Icon(Icons.add_alarm, size: 28),
                label: const Text('Saat ekle', style: TextStyle(fontSize: 18)),
              ),
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Renkler.bekliyor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '🔔 Her saatten ${BildirimServisi.onceDakika} dakika önce ve '
                'tam saatinde hatırlatılır.',
                style: const TextStyle(fontSize: 16),
              ),
            ),

            // 5) Aç / tok
            _baslik('5. Aç mı, tok mu?'),
            Row(
              children: [
                for (final a in AclikDurumu.values)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _secimKutusu(
                        secili: _aclik == a,
                        onTap: () => setState(() => _aclik = a),
                        resim: a.resim,
                        yazi: a.ad,
                      ),
                    ),
                  ),
              ],
            ),

            // 6) Renk
            _baslik('6. İlacın rengi (kutusu / hapı)'),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (var i = 0; i < ilacRenkleri.length; i++)
                  GestureDetector(
                    onTap: () => setState(() => _renk = i),
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: ilacRenkleri[i],
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: _renk == i ? Colors.black : Colors.black12,
                            width: _renk == i ? 4 : 1),
                      ),
                      child: _renk == i
                          ? const Icon(Icons.check,
                              color: Colors.white, size: 30)
                          : null,
                    ),
                  ),
              ],
            ),

            // 7) Stok
            _baslik('7. Kalan ilaç takibi'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('İlaç bitmeden uyar',
                  style: TextStyle(fontSize: 18)),
              value: _stokTakip,
              onChanged: (v) => setState(() => _stokTakip = v),
            ),
            if (_stokTakip)
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _stokKontrol,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(fontSize: 20),
                      decoration:
                          const InputDecoration(labelText: 'Kaç tane var?'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _esikKontrol,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(fontSize: 20),
                      decoration:
                          const InputDecoration(labelText: 'Kaç kalınca uyar?'),
                    ),
                  ),
                ],
              ),

            // 8) Not
            _baslik('8. Not (isteğe bağlı)'),
            TextField(
              controller: _notKontrol,
              style: const TextStyle(fontSize: 18),
              decoration:
                  const InputDecoration(labelText: 'ör. Bol su ile için'),
            ),

            const SizedBox(height: 24),
            if (_hata != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text('⚠️ $_hata',
                    style: const TextStyle(
                        fontSize: 18,
                        color: Renkler.gecikti,
                        fontWeight: FontWeight.bold)),
              ),
            FilledButton.icon(
              onPressed: _kaydet,
              icon: const Icon(Icons.save, size: 30),
              label: const Text('KAYDET'),
            ),
          ],
        ),
      ),
    );
  }
}
