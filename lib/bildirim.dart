import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzveri;
import 'package:timezone/timezone.dart' as tz;

import 'dil.dart';
import 'hesap.dart';

/// Cihazda zamanlanan (yerel) bildirimler; dış servis gerekmez.
///
/// - Uygulama her açıldığında ve arka plana alındığında hatırlatmalar yeniden kurulur; yani oyuncu
///   o gün girerse "ödülün hazır" bildirimi ertesi güne kayar, girmezse gösterilir.
/// - Uygulama arka plandayken (süreç yaşıyorsa) gelen "sıra sende" ve davet anında gösterilir.
///   Uygulama tamamen kapalıyken gelen sıra/davet için sunucudan itme (FCM/APNs) gerekir; o ayrı iştir.
class Bildirim with WidgetsBindingObserver {
  Bildirim._();
  static final Bildirim o = Bildirim._();

  static const _odul = 1, _hafta = 2, _ozlem = 3, _sira = 10, _davet = 11;
  final _eklenti = FlutterLocalNotificationsPlugin();
  bool _hazir = false;
  bool _onPlanda = true;
  bool get _destekli => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  /// İzin daha önce soruldu mu (yalnız bir kez, ilk biten oyundan sonra sorulur).
  bool izinSoruldu = false;

  Future<void> baslat() async {
    if (!_destekli || _hazir) return;
    try {
      tzveri.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation((await FlutterTimezone.getLocalTimezone()).identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
      }
      await _eklenti.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
        ),
      );
      izinSoruldu = (await SharedPreferences.getInstance()).getBool('bildirim_izin_soruldu') ?? false;
      _hazir = true;
      WidgetsBinding.instance.addObserver(this);
      await planla();
    } catch (e) {
      debugPrint('bildirim başlatılamadı: $e');
    }
  }

  /// Sistem izin penceresini açar (Android 13+, iOS). Verilmezse bildirimler sessizce gösterilmez.
  Future<void> izinIste() async {
    if (!_hazir) return;
    izinSoruldu = true;
    unawaited(SharedPreferences.getInstance().then((p) => p.setBool('bildirim_izin_soruldu', true)));
    try {
      await _eklenti.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
      await _eklenti.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, badge: true, sound: true);
      await planla();
    } catch (e) {
      debugPrint('bildirim izni: $e');
    }
  }

  static const _ayrinti = NotificationDetails(
    android: AndroidNotificationDetails('hatirlatma', 'Hatırlatmalar', channelDescription: 'Günlük ödül ve haftalık yarış hatırlatmaları', importance: Importance.defaultImportance, priority: Priority.defaultPriority),
    iOS: DarwinNotificationDetails(),
  );
  static const _oyunAyrinti = NotificationDetails(
    android: AndroidNotificationDetails('oyun', 'Oyun', channelDescription: 'Sıra sende ve oyun davetleri', importance: Importance.high, priority: Priority.high),
    iOS: DarwinNotificationDetails(),
  );

  /// Yerel saatle [gunSonra] gün sonraki [saat]:00.
  tz.TZDateTime _an(int gunSonra, int saat) {
    final s = tz.TZDateTime.now(tz.local);
    return tz.TZDateTime(tz.local, s.year, s.month, s.day, saat).add(Duration(days: gunSonra));
  }

  /// Hatırlatmaları baştan kurar. Bugün girildiği için hepsi en erken yarına düşer.
  Future<void> planla() async {
    if (!_hazir) return;
    try {
      for (final id in [_odul, _hafta, _ozlem]) {
        await _eklenti.cancel(id: id);
      }
      Future<void> kur(int id, tz.TZDateTime an, String baslik, String govde) => _eklenti.zonedSchedule(
            id: id,
            scheduledDate: an,
            notificationDetails: _ayrinti,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            title: baslik,
            body: govde,
          );
      if (!Hesap.o.misafir) {
        await kur(_odul, _an(1, 11), t('🎁 Günlük ödülün hazır'), t('Bugünkü altınını al, serini bozma.'));
      }
      // Haftalık yarış Pazar gece yarısı biter: Pazar 19:00'da hatırlat (bugün Pazar ve saat geçtiyse gelecek hafta).
      final simdi = tz.TZDateTime.now(tz.local);
      var pazar = _an((DateTime.sunday - simdi.weekday) % 7, 19);
      if (!pazar.isAfter(simdi.add(const Duration(hours: 1)))) pazar = pazar.add(const Duration(days: 7));
      await kur(_hafta, pazar, t('🏆 Haftalık yarış bu gece bitiyor'), t('Son oyunlarınla sıranı yükselt, ilk 10 altın kazanıyor.'));
      await kur(_ozlem, _an(3, 18), t('🃏 Masa seni bekliyor'), t('Bir el Emlak Deal? Botlar da arkadaşların da hazır.'));
    } catch (e) {
      debugPrint('bildirim planlanamadı: $e');
    }
  }

  Future<void> _simdi(int id, String baslik, String govde) async {
    if (!_hazir || _onPlanda) return;
    try {
      await _eklenti.show(id: id, title: baslik, body: govde, notificationDetails: _oyunAyrinti);
    } catch (_) {}
  }

  /// Online oyunda sıra oyuncuya geçti (yalnız uygulama arka plandaysa gösterilir).
  Future<void> siraSende() => _simdi(_sira, t('⏳ Sıra sende!'), t('Rakiplerin seni bekliyor, hamleni yap.'));

  /// Arkadaş oyuna çağırdı (yalnız uygulama arka plandaysa gösterilir).
  Future<void> davet(String kim, String oda) => _simdi(_davet, t('🎉 Oyun daveti'), t('{kim} seni "{oda}" odasına çağırıyor.', {'kim': kim, 'oda': oda}));

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _onPlanda = state == AppLifecycleState.resumed;
    if (_onPlanda) {
      // geri dönüldü: bekleyen "sıra sende"/davet bildirimi artık gereksiz
      unawaited(_eklenti.cancel(id: _sira).catchError((_) {}));
      unawaited(_eklenti.cancel(id: _davet).catchError((_) {}));
    } else if (state == AppLifecycleState.paused) {
      unawaited(planla());
    }
  }
}
