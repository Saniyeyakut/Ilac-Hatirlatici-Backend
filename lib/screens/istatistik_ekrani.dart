import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/aile_servisi.dart';
import '../services/depo.dart';
import '../services/ses_servisi.dart';
import '../tema.dart';
import '../widgets/ortak.dart';

/// İlaç uyumu istatistikleri: yüzde, günlük çubuk grafik, ilaç bazında uyum.
class IstatistikEkrani extends StatefulWidget {
  const IstatistikEkrani({super.key});

  @override
  State<IstatistikEkrani> createState() => _IstatistikEkraniState();
}

class _IstatistikEkraniState extends State<IstatistikEkrani> {
  int _gunSayisi = 7;

  static Color oranRengi(double oran) {
    if (oran >= 0.8) return Renkler.alindi;
    if (oran >= 0.5) return Renkler.uyari;
    return Renkler.gecikti;
  }

  static String yorum(int yuzde) {
    if (yuzde >= 90) return 'Harika! Çok düzenli kullanıyorsunuz.';
    if (yuzde >= 80) return 'Çok iyi gidiyorsunuz.';
    if (yuzde >= 50) return 'Fena değil, ama bazı ilaçlar kaçıyor.';
    return 'Dikkat! İlaçların çoğu alınmıyor.';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: depo,
      builder: (context, _) {
        final simdi = DateTime.now();
        final u = depo.uyum(simdi, gunSayisi: _gunSayisi);
        final seri = depo.seri(simdi);
        final grafikGunleri = [
          for (var i = 6; i >= 0; i--) simdi.subtract(Duration(days: i))
        ];

        String sesliOzet() {
          if (u.planlanan == 0) return 'Henüz istatistik yok.';
          return 'Son $_gunSayisi günde ilaç uyumunuz yüzde ${u.yuzde}. '
              '${u.alinan} ilaç aldınız, ${u.kacirilan} ilaç kaçırdınız. '
              '${yorum(u.yuzde)}';
        }

        return Scaffold(
          appBar: AppBar(title: const Text('İstatistik')),
          body: u.planlanan == 0 && depo.ilaclar.isEmpty
              ? const Center(
                  child: BosDurum(
                      resim: '📊',
                      yazi: 'İlaç ekleyip kullandıkça\nistatistikler burada görünecek.'))
              : ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(
                              value: 7,
                              label: Text('Son 7 gün',
                                  style: TextStyle(fontSize: 18))),
                          ButtonSegment(
                              value: 30,
                              label: Text('Son 30 gün',
                                  style: TextStyle(fontSize: 18))),
                        ],
                        selected: {_gunSayisi},
                        onSelectionChanged: (s) =>
                            setState(() => _gunSayisi = s.first),
                      ),
                    ),

                    // Büyük yüzde dairesi
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            SizedBox(
                              width: 170,
                              height: 170,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  CircularProgressIndicator(
                                    value: u.oran,
                                    strokeWidth: 16,
                                    color: oranRengi(u.oran),
                                    backgroundColor: Colors.black12,
                                  ),
                                  Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text('%${u.yuzde}',
                                            style: TextStyle(
                                                fontSize: 44,
                                                fontWeight: FontWeight.bold,
                                                color: oranRengi(u.oran))),
                                        const Text('uyum',
                                            style: TextStyle(fontSize: 18)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(yorum(u.yuzde),
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.titleLarge),
                            if (seri > 1) ...[
                              const SizedBox(height: 6),
                              Text('🔥 $seri gündür hiç ilaç kaçırmadınız',
                                  style: const TextStyle(fontSize: 18)),
                            ],
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                _SayiKutusu(
                                    sayi: u.alinan,
                                    yazi: 'alındı',
                                    renk: Renkler.alindi),
                                _SayiKutusu(
                                    sayi: u.atlanan,
                                    yazi: 'atlandı',
                                    renk: Renkler.atlandi),
                                _SayiKutusu(
                                    sayi: u.kacirilan,
                                    yazi: 'kaçırıldı',
                                    renk: Renkler.gecikti),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Son 7 gün çubuk grafik
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Son 7 gün',
                                style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 170,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  for (final g in grafikGunleri)
                                    Expanded(
                                      child: _Cubuk(
                                        gun: g,
                                        ozet: depo.gunUyumu(g, simdi),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // İlaç bazında
                    if (depo.ilaclar.isNotEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('İlaçlara göre',
                                  style:
                                      Theme.of(context).textTheme.titleLarge),
                              for (final ilac in depo.ilaclar)
                                Builder(builder: (context) {
                                  final iu = depo.uyum(simdi,
                                      gunSayisi: _gunSayisi, ilacId: ilac.id);
                                  return Padding(
                                    padding:
                                        const EdgeInsets.only(top: 14),
                                    child: Row(
                                      children: [
                                        IlacSimgesi(ilac: ilac, boyut: 44),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                  iu.planlanan == 0
                                                      ? '${ilac.ad}  –'
                                                      : '${ilac.ad}  %${iu.yuzde}',
                                                  style: const TextStyle(
                                                      fontSize: 18,
                                                      fontWeight:
                                                          FontWeight.bold)),
                                              const SizedBox(height: 4),
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                child:
                                                    LinearProgressIndicator(
                                                  value: iu.oran,
                                                  minHeight: 12,
                                                  color: oranRengi(iu.oran),
                                                  backgroundColor:
                                                      Colors.black12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                            ],
                          ),
                        ),
                      ),

                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: FilledButton.icon(
                        onPressed: () => SesServisi.konus(sesliOzet()),
                        icon: const Icon(Icons.volume_up_rounded, size: 32),
                        label: const Text('SESLİ DİNLE'),
                      ),
                    ),
                    if (depo.ayarlar.aileVar)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: OutlinedButton.icon(
                          onPressed: () => aileyeHaberVerPenceresi(context,
                              baslik: 'Durumu aileme gönder',
                              mesaj: '${AileServisi.gunDurumuMesaji(simdi)}\n'
                                  'Son $_gunSayisi gün ilaç uyumu: %${u.yuzde}'),
                          icon: const Icon(Icons.family_restroom),
                          label: const Text('Aileme gönder'),
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }
}

class _SayiKutusu extends StatelessWidget {
  final int sayi;
  final String yazi;
  final Color renk;
  const _SayiKutusu(
      {required this.sayi, required this.yazi, required this.renk});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: renk.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text('$sayi',
                  style: TextStyle(
                      fontSize: 28, fontWeight: FontWeight.bold, color: renk)),
              Text(yazi, style: const TextStyle(fontSize: 15)),
            ],
          ),
        ),
      );
}

class _Cubuk extends StatelessWidget {
  final DateTime gun;
  final UyumOzeti ozet;
  const _Cubuk({required this.gun, required this.ozet});

  @override
  Widget build(BuildContext context) {
    final bos = ozet.planlanan == 0;
    final oran = bos ? 0.0 : ozet.oran;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(bos ? '–' : '%${ozet.yuzde}',
              style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 4),
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: bos ? 0.03 : (oran < 0.05 ? 0.05 : oran),
                child: Container(
                  decoration: BoxDecoration(
                    color: bos
                        ? Colors.black12
                        : _IstatistikEkraniState.oranRengi(oran),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(6)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(DateFormat('E', 'tr_TR').format(gun),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
