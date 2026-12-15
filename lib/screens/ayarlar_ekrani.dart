import 'package:flutter/material.dart';

import '../services/aile_servisi.dart';
import '../services/bildirim_servisi.dart';
import '../services/depo.dart';
import '../services/ses_servisi.dart';
import '../tema.dart';

/// Ayarlar: isim, yazı boyutu, ses, aile bildirimi.
class AyarlarEkrani extends StatefulWidget {
  const AyarlarEkrani({super.key});

  @override
  State<AyarlarEkrani> createState() => _AyarlarEkraniState();
}

class _AyarlarEkraniState extends State<AyarlarEkrani> {
  final _isim = TextEditingController();
  final _aileAdi = TextEditingController();
  final _aileTel = TextEditingController();

  @override
  void initState() {
    super.initState();
    _isim.text = depo.ayarlar.kullaniciAdi;
    _aileAdi.text = depo.ayarlar.aileAdi;
    _aileTel.text = depo.ayarlar.aileTelefon;
    AileServisi.smsIzniKontrol().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _isim.dispose();
    _aileAdi.dispose();
    _aileTel.dispose();
    super.dispose();
  }

  Future<void> _degistir(void Function(Ayarlar a) degisiklik) async {
    final yeni = depo.ayarlar.kopya();
    degisiklik(yeni);
    await depo.ayarlariKaydet(yeni);
  }

  Future<void> _yaziKaydet() async {
    await _degistir((a) {
      a.kullaniciAdi = _isim.text.trim();
      a.aileAdi = _aileAdi.text.trim();
      a.aileTelefon = _aileTel.text.trim();
    });
    if (depo.ayarlar.aileVar && depo.ayarlar.aileOtomatikSms) {
      await AileServisi.smsIzniIste();
      await AileServisi.otomatikKontrolleriKur();
    }
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    setState(() {});
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Kaydedildi')));
  }

  Widget _baslik(String yazi) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
        child: Text(yazi, style: Theme.of(context).textTheme.titleLarge),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: depo,
      builder: (context, _) {
        final a = depo.ayarlar;
        return Scaffold(
          appBar: AppBar(title: const Text('Ayarlar')),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              // Kişi
              _baslik('👤 Kullanıcı'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _isim,
                  style: const TextStyle(fontSize: 20),
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                      labelText: 'Size nasıl seslenelim? (ör. Ayşe Teyze)'),
                ),
              ),

              // Yazı boyutu
              _baslik('🔠 Yazı boyutu'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SegmentedButton<double>(
                  segments: const [
                    ButtonSegment(value: 1.0, label: Text('Normal')),
                    ButtonSegment(value: 1.3, label: Text('Büyük')),
                    ButtonSegment(value: 1.6, label: Text('Çok büyük')),
                  ],
                  selected: {a.yaziBoyutu},
                  onSelectionChanged: (s) =>
                      _degistir((y) => y.yaziBoyutu = s.first),
                ),
              ),

              // Ses
              _baslik('🔊 Sesli anons'),
              if (!SesServisi.turkceVar)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    '⚠️ Telefonda Türkçe ses paketi bulunamadı. '
                    'Ayarlar > Sistem > Dil > Metin okuma bölümünden Türkçe yükleyin.',
                    style: TextStyle(fontSize: 16, color: Renkler.uyari),
                  ),
                ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                title: const Text('İlaç saati gelince sesli oku',
                    style: TextStyle(fontSize: 18)),
                subtitle: const Text('Uygulama açıkken çalışır'),
                value: a.otomatikSes,
                onChanged: (v) => _degistir((y) => y.otomatikSes = v),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    const Text('Yavaş', style: TextStyle(fontSize: 16)),
                    Expanded(
                      child: Slider(
                        min: 0.3,
                        max: 0.6,
                        divisions: 6,
                        value: a.sesHizi.clamp(0.3, 0.6),
                        onChanged: (v) => _degistir((y) => y.sesHizi = v),
                        onChangeEnd: (v) async {
                          await SesServisi.hizAyarla(v);
                          await SesServisi.konus('Ses hızı bu şekilde.');
                        },
                      ),
                    ),
                    const Text('Hızlı', style: TextStyle(fontSize: 16)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: OutlinedButton.icon(
                  onPressed: () => SesServisi.konus(
                      '${a.kullaniciAdi.isEmpty ? '' : '${a.kullaniciAdi}, '}'
                      'ilaç zamanı geldiğinde sizi böyle uyaracağım.'),
                  icon: const Icon(Icons.play_arrow, size: 30),
                  label: const Text('Sesi dene'),
                ),
              ),

              // Aile
              _baslik('👨‍👩‍👧 Aile bildirimi'),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'İlaç alınmazsa bu kişiye haber verilir.',
                  style: TextStyle(fontSize: 16, color: Renkler.soluk),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    TextField(
                      controller: _aileAdi,
                      style: const TextStyle(fontSize: 20),
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                          labelText: 'Yakınınızın adı (ör. Kızım Elif)'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _aileTel,
                      style: const TextStyle(fontSize: 20),
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                          labelText: 'Telefonu (ör. 0532 123 45 67)'),
                    ),
                  ],
                ),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                title: const Text('İlaç alınmazsa otomatik SMS gönder',
                    style: TextStyle(fontSize: 18)),
                subtitle: Text(
                    'Saatinden 30 dk sonra, uygulama kapalı olsa da. '
                    '${AileServisi.smsIzni ? 'SMS izni verildi ✅' : 'SMS izni gerekli'}'),
                value: a.aileOtomatikSms,
                onChanged: (v) async {
                  await _degistir((y) => y.aileOtomatikSms = v);
                  if (v) await AileServisi.smsIzniIste();
                  await AileServisi.otomatikKontrolleriKur();
                  if (mounted) setState(() {});
                },
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                title: const Text('Uygulamada “Aileme haber ver” diye sor',
                    style: TextStyle(fontSize: 18)),
                value: a.aileyeKacirinca,
                onChanged: (v) => _degistir((y) => y.aileyeKacirinca = v),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      onPressed: _yaziKaydet,
                      icon: const Icon(Icons.save, size: 28),
                      label: const Text('KAYDET'),
                    ),
                    const SizedBox(height: 8),
                    if (a.aileVar)
                      OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await AileServisi.denemeSmsiGonder();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(ok
                                  ? 'Deneme SMS\'i gönderildi'
                                  : 'SMS gönderilemedi. SMS iznini kontrol edin.')));
                        },
                        icon: const Icon(Icons.sms),
                        label: const Text('Deneme SMS\'i gönder'),
                      ),
                  ],
                ),
              ),

              // İzinler
              _baslik('🔔 Bildirimler'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await BildirimServisi.izinIste();
                    await BildirimServisi.tumunuKur(depo.ilaclar,
                        isim: depo.ayarlar.kullaniciAdi);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Hatırlatmalar yeniden kuruldu')));
                  },
                  icon: const Icon(Icons.notifications_active),
                  label: const Text('Bildirim izinlerini kontrol et'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
