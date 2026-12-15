import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/depo.dart';
import '../tema.dart';
import '../widgets/ortak.dart';

/// Aylık takvim: her gün rengiyle ilaç durumunu gösterir.
///   yeşil = hepsi alındı, turuncu = bir kısmı, kırmızı = hiç alınmadı.
/// Bir güne dokununca o günün ilaçları listelenir (geçmiş günler de işaretlenebilir).
class TakvimEkrani extends StatefulWidget {
  const TakvimEkrani({super.key});

  @override
  State<TakvimEkrani> createState() => _TakvimEkraniState();
}

class _TakvimEkraniState extends State<TakvimEkrani> {
  late DateTime _ay; // gösterilen ayın 1'i
  late DateTime _secili;

  static const _gunAdlari = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

  @override
  void initState() {
    super.initState();
    final b = DateTime.now();
    _secili = DateTime(b.year, b.month, b.day);
    _ay = DateTime(b.year, b.month);
  }

  Color? _gunRengi(DateTime gun, DateTime simdi) {
    final bugun = DateTime(simdi.year, simdi.month, simdi.day);
    if (gun.isAfter(bugun)) return null;
    final u = depo.gunUyumu(gun, simdi);
    if (u.planlanan == 0) return null;
    if (u.alinan == u.planlanan) return Renkler.alindi;
    if (u.alinan == 0) {
      return gun == bugun ? Renkler.uyari : Renkler.gecikti;
    }
    return Renkler.uyari;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: depo,
      builder: (context, _) {
        final simdi = DateTime.now();
        final bugun = DateTime(simdi.year, simdi.month, simdi.day);
        final ilkGun = _ay.weekday - 1; // Pazartesi = 0
        final gunSayisi = DateTime(_ay.year, _ay.month + 1, 0).day;
        final dozlar = depo.gununDozlari(_secili);

        return Scaffold(
          appBar: AppBar(title: const Text('Takvim')),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              // Ay başlığı
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      iconSize: 36,
                      tooltip: 'Önceki ay',
                      onPressed: () => setState(
                          () => _ay = DateTime(_ay.year, _ay.month - 1)),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Text(
                        DateFormat('MMMM y', 'tr_TR').format(_ay),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      iconSize: 36,
                      tooltip: 'Sonraki ay',
                      onPressed: () => setState(
                          () => _ay = DateTime(_ay.year, _ay.month + 1)),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),

              // Gün adları + günler
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  children: [
                    for (final g in _gunAdlari)
                      Center(
                          child: Text(g,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14))),
                    for (var i = 0; i < ilkGun; i++) const SizedBox(),
                    for (var d = 1; d <= gunSayisi; d++)
                      Builder(builder: (context) {
                        final gun = DateTime(_ay.year, _ay.month, d);
                        final renk = _gunRengi(gun, simdi);
                        final secili = gun == _secili;
                        return InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => setState(() => _secili = gun),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: renk?.withValues(alpha: 0.85),
                              border: secili
                                  ? Border.all(color: Colors.black, width: 3)
                                  : gun == bugun
                                      ? Border.all(
                                          color: Renkler.ana, width: 2)
                                      : null,
                            ),
                            child: Text('$d',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: renk != null
                                        ? Colors.white
                                        : Renkler.yazi)),
                          ),
                        );
                      }),
                  ],
                ),
              ),

              // Açıklama
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    _Aciklama(renk: Renkler.alindi, yazi: 'Hepsi alındı'),
                    _Aciklama(renk: Renkler.uyari, yazi: 'Bir kısmı'),
                    _Aciklama(renk: Renkler.gecikti, yazi: 'Alınmadı'),
                  ],
                ),
              ),

              // Seçili günün ilaçları
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
                child: Text(
                  DateFormat('d MMMM, EEEE', 'tr_TR').format(_secili),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (dozlar.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('Bu gün için ilaç yok.',
                      style: TextStyle(fontSize: 18)),
                )
              else
                for (final d in dozlar)
                  DozKarti(doz: d, isaretlenebilir: !_secili.isAfter(bugun)),
            ],
          ),
        );
      },
    );
  }
}

class _Aciklama extends StatelessWidget {
  final Color renk;
  final String yazi;
  const _Aciklama({required this.renk, required this.yazi});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(color: renk, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(yazi, style: const TextStyle(fontSize: 15)),
        ],
      );
}
