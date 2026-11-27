import 'package:test/test.dart';

import '../bin/db.dart';

void main() {
  group('moderasyon', () {
    test('engellemek geliştirici için şikayet kaydı açar, tekrar engellemek çift kayıt açmaz', () {
      final db = Db(':memory:');
      final a = db.sosyal('google', 'g-a', nick: 'Ayse').id!;
      db.sosyal('google', 'g-b', nick: 'Bora');
      expect(db.engelle(a, 'Bora', true), isNull);
      expect(db.engelle(a, 'Bora', true), isNull);
      expect(db.testSayi("SELECT COUNT(*) FROM sikayetler WHERE kim = $a AND neden = 'engel'"), 1);
      expect(db.sikayetListe().first['neden'], 'engel');
    });

    test('yasaklanan hesabın oturumları kapanır, adı sıfırlanır, şikayetleri işlenmiş sayılır', () {
      final db = Db(':memory:');
      final a = db.sosyal('google', 'g-a', nick: 'Ayse').id!;
      final b = db.sosyal('google', 'g-b', nick: 'Kotu');
      expect(db.oturumKim(b.token), b.id);
      db.sikayetEt(a, 'Kotu', 'hakaret', null, 'oyun');
      expect(db.yasakla('Kotu', true), isNull);
      expect(db.oturumKim(b.token), isNull);
      expect(db.yasakliMi(b.id!), isTrue);
      expect(db.nickOf(b.id!), startsWith('Oyuncu-'));
      expect(db.testSayi("SELECT COUNT(*) FROM sikayetler WHERE hedef = ${b.id} AND durum = 'yeni'"), 0);
      final yeni = db.sosyal('google', 'g-b');
      expect(db.oturumKim(yeni.token), isNull, reason: 'yeni oturum da kabul edilmez');
      expect(db.yasakla(db.nickOf(b.id!)!, false), isNull);
      expect(db.yasakliMi(b.id!), isFalse);
    });

    test('bilinmeyen oyuncu yasaklanamaz', () {
      expect(Db(':memory:').yasakla('YokBoyle', true), isNotNull);
    });
  });
}
