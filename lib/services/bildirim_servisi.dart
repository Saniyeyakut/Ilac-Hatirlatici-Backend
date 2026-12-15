import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/ilac.dart';
import '../utils/zaman.dart';
import 'anons_metinleri.dart';

/// Telefonda yerel bildirimleri kurar ve iptal eder.
///
/// Her ilaç saati için İKİ bildirim kurulur:
///   1) Saatinden [onceDakika] (10) dakika önce: "10 dakika sonra ilacınız var"
///   2) Tam saatinde: "İlaç zamanı!"
///
/// Bildirim kimlikleri: ilacId * 100 + (saat sırası * 2) (+1 tam saat için)
///   ilacId * 100 + 98 -> stok uyarısı
///   ilacId * 100 + 99 -> ertelenmiş hatırlatma
class BildirimServisi {
  static const onceDakika = 10;
  static const enFazlaSaat = 12;

  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _hazir = false;

  /// Bildirime dokunulunca çağrılır. Payload: "ilacId|HH:mm"
  static void Function(String payload)? bildirimeDokunuldu;

  static const _kanal = AndroidNotificationDetails(
    'ilac_hatirlatma',
    'İlaç Hatırlatmaları',
    channelDescription: 'İlaç saati geldiğinde gösterilen hatırlatmalar',
    importance: Importance.max,
    priority: Priority.high,
    category: AndroidNotificationCategory.reminder,
    styleInformation: BigTextStyleInformation(''),
  );
  static const _detay = NotificationDetails(
    android: _kanal,
    iOS: DarwinNotificationDetails(),
  );

  static Future<void> baslat() async {
    if (kIsWeb) return;
    tzdata.initializeTimeZones();
    try {
      final bolge = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(bolge.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    }

    const ayarlar = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(
      settings: ayarlar,
      onDidReceiveNotificationResponse: (yanit) {
        final p = yanit.payload;
        if (p != null) bildirimeDokunuldu?.call(p);
      },
    );
    _hazir = true;
  }

  /// Uygulama kapalıyken bir bildirime dokunularak açıldıysa onun payload'ı.
  static Future<String?> acilisBildirimi() async {
    if (!_hazir) return null;
    final d = await _plugin.getNotificationAppLaunchDetails();
    if (d?.didNotificationLaunchApp ?? false) {
      return d!.notificationResponse?.payload;
    }
    return null;
  }

  /// Bildirim ve (Android'de) tam zamanlı alarm izni ister.
  static Future<void> izinIste() async {
    if (!_hazir) return;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    if (await android?.canScheduleExactNotifications() == false) {
      await android?.requestExactAlarmsPermission();
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    await ios?.requestPermissions(alert: true, badge: true, sound: true);
  }

  /// Tam zamanlı alarm izni yoksa yaklaşık zamanlı moda düşer.
  static Future<AndroidScheduleMode> _mod() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final tamZaman = await android?.canScheduleExactNotifications() ?? true;
    return tamZaman
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  /// Verilen saatin bir sonraki gerçekleşme anı (bugün geçtiyse yarın).
  static tz.TZDateTime _sonraki(int saat, int dakika) {
    final simdi = tz.TZDateTime.now(tz.local);
    var z = tz.TZDateTime(
        tz.local, simdi.year, simdi.month, simdi.day, saat, dakika);
    if (!z.isAfter(simdi)) z = z.add(const Duration(days: 1));
    return z;
  }

  /// İlacın her saati için her gün tekrarlayan 2 bildirim kurar.
  static Future<void> ilacIcinKur(Ilac ilac, {String isim = ''}) async {
    if (!_hazir) return;
    await ilacIcinIptal(ilac.id);
    final mod = await _mod();
    final resim = ilac.tur.resim;

    for (var i = 0; i < ilac.saatler.length && i < enFazlaSaat; i++) {
      final saat = ilac.saatler[i];
      final t = saatCoz(saat);
      final payload = '${ilac.id}|$saat';

      // 1) 10 dakika önce
      final onceAni = DateTime(2000, 1, 1, t.hour, t.minute)
          .subtract(const Duration(minutes: onceDakika));
      await _plugin.zonedSchedule(
        id: ilac.id * 100 + i * 2,
        title: '⏰ $onceDakika dakika sonra: ${ilac.ad}',
        body: '$resim ${ilac.dozMetni} • saat $saat'
            '${ilac.aclik.sesli.isEmpty ? '' : ' • ${ilac.aclik.ad}'}',
        scheduledDate: _sonraki(onceAni.hour, onceAni.minute),
        notificationDetails: _detay,
        androidScheduleMode: mod,
        matchDateTimeComponents: DateTimeComponents.time, // her gün
        payload: payload,
      );

      // 2) Tam saatinde
      await _plugin.zonedSchedule(
        id: ilac.id * 100 + i * 2 + 1,
        title: '$resim İlaç zamanı: ${ilac.ad}',
        body: AnonsMetinleri.dozZamani(isim, ilac, saat),
        scheduledDate: _sonraki(t.hour, t.minute),
        notificationDetails: _detay,
        androidScheduleMode: mod,
        matchDateTimeComponents: DateTimeComponents.time, // her gün
        payload: payload,
      );
    }
  }

  static Future<void> ilacIcinIptal(int ilacId) async {
    if (!_hazir) return;
    final bekleyenler = await _plugin.pendingNotificationRequests();
    for (final b in bekleyenler) {
      if (b.id ~/ 100 == ilacId) await _plugin.cancel(id: b.id);
    }
  }

  /// Uygulama açılınca tüm hatırlatmaları yeniden kurar (güncel kalsın diye).
  static Future<void> tumunuKur(List<Ilac> ilaclar, {String isim = ''}) async {
    if (!_hazir) return;
    await _plugin.cancelAll();
    for (final ilac in ilaclar) {
      await ilacIcinKur(ilac, isim: isim);
    }
  }

  /// Dozu [dakika] sonra tekrar hatırlatır.
  static Future<void> ertele(Ilac ilac, String saat, {int dakika = 10}) async {
    if (!_hazir) return;
    await _plugin.zonedSchedule(
      id: ilac.id * 100 + 99,
      title: '⏰ Tekrar hatırlatma: ${ilac.ad}',
      body: '${ilac.tur.resim} ${ilac.dozMetni}',
      scheduledDate: tz.TZDateTime.now(tz.local).add(Duration(minutes: dakika)),
      notificationDetails: _detay,
      androidScheduleMode: await _mod(),
      payload: '${ilac.id}|$saat',
    );
  }

  static Future<void> stokUyarisi(Ilac ilac) async {
    if (!_hazir) return;
    await _plugin.show(
      id: ilac.id * 100 + 98,
      title: '⚠️ ${ilac.ad} azalıyor',
      body: AnonsMetinleri.stokAz(ilac),
      notificationDetails: _detay,
    );
  }
}
