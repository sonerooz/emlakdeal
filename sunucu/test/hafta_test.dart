import 'package:test/test.dart';

import '../bin/db.dart';

void main() {
  test('hafta kodu Türkiye saatiyle Pazartesi başlar', () {
    // 2026-11-29 Pazar 23:30 TR = 20:30 UTC -> hafta 23 Kasım Pazartesi
    expect(Db.haftaKodu(an: DateTime.utc(2026, 11, 29, 20, 30)), '2026-11-23');
    // 2026-11-30 Pazartesi 00:10 TR = 29 Kasım 21:10 UTC -> yeni hafta
    expect(Db.haftaKodu(an: DateTime.utc(2026, 11, 29, 21, 10)), '2026-11-30');
    expect(Db.haftaKodu(an: DateTime.utc(2026, 11, 29, 21, 10), geri: 1), '2026-11-23');
  });

  test('puanlar birikir, sıra puana göredir, misafir listede görünmez', () {
    final db = Db(':memory:');
    final a = db.sosyal('google', 'g-a', nick: 'Ayse').id!;
    final b = db.sosyal('google', 'g-b', nick: 'Burak').id!;
    final m = db.misafir('cihaz-m-0123456789abcdef').id;
    db.sonuc(a, kazandi: true, rakip: 1, online: false, zorluk: 2, altinVer: false); // 10
    db.sonuc(b, kazandi: true, rakip: 2, online: true, altinVer: false); // 25
    db.sonuc(b, kazandi: false, rakip: 1, online: false, altinVer: false); // 2
    db.sonuc(m, kazandi: true, rakip: 1, online: false, zorluk: 1, altinVer: false); // 7 (misafir)

    final h = db.haftaLiderlik(a);
    final ilk = h['ilk'] as List;
    expect(ilk.map((e) => e['nick']), ['Burak', 'Ayse']);
    expect(ilk.first['puan'], 27);
    expect(ilk.first.containsKey('id'), isFalse, reason: 'hesap numarası dışarı verilmez');
    expect(h['ben'], {'puan': 10, 'sira': 2, 'misafir': false});
    expect(h['kalanSaniye'], inInclusiveRange(1, 7 * 86400));
    expect(h['odul'], isNull);

    final hm = db.haftaLiderlik(m);
    expect(hm['ben'], {'puan': 7, 'sira': 0, 'misafir': true});
    expect(db.haftaLiderlik(null).containsKey('ben'), isFalse);
  });

  test('geçen haftanın ödülü bir kez verilir', () {
    final db = Db(':memory:');
    final a = db.sosyal('google', 'g-a', nick: 'Ayse').id!;
    final b = db.sosyal('google', 'g-b', nick: 'Burak').id!;
    final gecen = Db.haftaKodu(geri: 1);
    db.testSql("INSERT INTO hafta_puan (kullanici_id, hafta, puan, oyun, galibiyet) VALUES ($a, '$gecen', 90, 5, 3), ($b, '$gecen', 40, 4, 1)");
    final onceA = db.altinOku(a), onceB = db.altinOku(b);

    final ha = db.haftaLiderlik(a);
    expect(ha['odul'], {'hafta': gecen, 'sira': 1, 'altin': 2000});
    expect(db.altinOku(a), onceA + 2000);
    expect(ha['profil'], isNotNull);
    expect(db.haftaLiderlik(a)['odul'], isNull, reason: 'ikinci kez verilmez');
    expect(db.altinOku(a), onceA + 2000);

    expect(db.haftaLiderlik(b)['odul'], {'hafta': gecen, 'sira': 2, 'altin': 1200});
    expect(db.altinOku(b), onceB + 1200);
  });

  test('ödül tablosu: ilk 3 ayrı, 4-10 aynı, 11+ yok', () {
    expect([for (var i = 0; i <= 11; i++) Db.haftaOdulu(i)], [0, 2000, 1200, 800, 300, 300, 300, 300, 300, 300, 300, 0]);
  });
}
