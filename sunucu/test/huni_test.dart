import 'package:test/test.dart';

import '../bin/db.dart';

String _gun(int once) => DateTime.now().toUtc().subtract(Duration(days: once)).toIso8601String();

void main() {
  test('huni: kayıt kümesi, oyun ve tutunma sayıları', () {
    final db = Db(':memory:');
    final a = db.misafir('cihaz-a-0123456789abcdef').id;
    final b = db.misafir('cihaz-b-0123456789abcdef').id;
    final c = db.misafir('cihaz-c-0123456789abcdef').id;
    // üçü de 3 gün önce kaydoldu; yalnız a ertesi gün döndü
    final g3 = _gun(3), g2 = _gun(2);
    db.testSql("UPDATE kullanicilar SET olusturma = '$g3', son_giris = '$g3'");
    db.testSql('DELETE FROM etkin_gun');
    for (final id in [a, b, c]) {
      db.testSql("INSERT INTO etkin_gun VALUES ($id, '${g3.substring(0, 10)}')");
    }
    db.testSql("INSERT INTO etkin_gun VALUES ($a, '${g2.substring(0, 10)}')");
    db.olayKaydet(kullaniciId: a, ad: 'oyun_basladi');
    db.olayKaydet(kullaniciId: b, ad: 'oyun_basladi');
    db.olayKaydet(kullaniciId: a, ad: 'ogretici_bitti');
    db.sonuc(a, kazandi: true, rakip: 1, online: false, altinVer: false);

    final h = db.huni();
    final k = (h['kumeler'] as List).single as Map<String, dynamic>;
    expect(k['yeni'], 3);
    expect(k['ogretici'], 1);
    expect(k['oyunBasladi'], 2);
    expect(k['oyunBitti'], 1);
    expect(k['online'], 0);
    expect(k['d1'], 1);
    expect(k['d3'], 0);
    expect(k['d7'], isNull, reason: 'henüz 7. güne gelinmedi: 0 ile karışmamalı');
    expect((h['olaylar'] as List).map((o) => o['ad']), containsAll(['oyun_basladi', 'ogretici_bitti']));
    expect(db.ozet()['huni'], isNotNull);
  });

  test('kayıt ve oturum kullanımı bugünü etkin sayar; hesap silinince kayıt gider', () {
    final db = Db(':memory:');
    final m = db.misafir('cihaz-e-0123456789abcdef');
    expect(db.testSayi('SELECT count(*) FROM etkin_gun WHERE kullanici_id = ${m.id}'), 1);
    expect(db.oturumKim(m.token), m.id);
    expect(db.testSayi('SELECT count(*) FROM etkin_gun WHERE kullanici_id = ${m.id}'), 1, reason: 'aynı gün ikinci kez yazılmaz');
    db.hesapSil(m.id);
    expect(db.testSayi('SELECT count(*) FROM etkin_gun'), 0);
  });
}
