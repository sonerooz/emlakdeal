"""Emlak Deal ölçüm raporu: canlı veritabanını SALT OKUNUR açar, yalnız sayıları yazar.
(Ad, e-posta, anahtar yazdırmaz; hiçbir şeyi değiştirmez.)   python sunucu/deploy/lxc/rapor.py [gün=14]

Sütunlar: yeni = o gün açılan hesap, giriş = Google/Apple/e-posta bağlamış, öğr = öğreticiyi bitirmiş/atlamış,
başl = en az bir oyun başlatmış, bitti = en az bir oyun bitirmiş, onl = çevrim içi oyun bitirmiş,
G1/G3/G7 = kayıttan 1/3/7 gün sonra yeniden gelmiş ('-' = o güne henüz gelinmedi).
etkin_gun tablosu sunucu güncellenene dek yoksa etkinlik; kayıt, son giriş, olay ve biten oyun günlerinden çıkarılır
(bu durumda G1/G3/G7 olduğundan DÜŞÜK görünür: aradaki açılışlar kayıtlı değildir)."""
import base64, sys, paramiko

sys.stdout.reconfigure(encoding="utf-8")
GUN = int(sys.argv[1]) if len(sys.argv) > 1 else 14

IC = r'''
import sqlite3, datetime
GUN = %d
d = sqlite3.connect("file:/opt/emlakdeal/src/sunucu/emlakdeal.db?mode=ro", uri=True)
def q(s, *a):
    return d.execute(s, a).fetchall()
var = bool(q("SELECT 1 FROM sqlite_master WHERE name='etkin_gun'"))
ETKIN = "etkin_gun" if var else """(SELECT id kullanici_id, substr(olusturma,1,10) gun FROM kullanicilar
  UNION SELECT id, substr(son_giris,1,10) FROM kullanicilar
  UNION SELECT kullanici_id, substr(tarih,1,10) FROM olaylar WHERE kullanici_id IS NOT NULL
  UNION SELECT kullanici_id, substr(tarih,1,10) FROM oyun_gecmisi)"""
bugun = datetime.datetime.utcnow().date()
bas = (bugun - datetime.timedelta(days=GUN)).isoformat()
GIRISLI = "(eposta IS NOT NULL OR google_id IS NOT NULL OR facebook_id IS NOT NULL OR apple_id IS NOT NULL)"
print("etkinlik kaynagi:", "etkin_gun tablosu" if var else "TAHMIN (etkin_gun yok: sunucu guncellenmemis)")
print("toplam hesap:", q("SELECT count(*) FROM kullanicilar")[0][0], " girisli:", q("SELECT count(*) FROM kullanicilar WHERE " + GIRISLI)[0][0],
      " en az 1 oyun bitirmis:", q("SELECT count(DISTINCT kullanici_id) FROM oyun_gecmisi")[0][0])
print()
print("KAYIT GUNUNE GORE          yeni giris  ogr basl bitti  onl   G1   G3   G7")
top = [0] * 6
for g, n in q("SELECT substr(olusturma,1,10) g, count(*) FROM kullanicilar WHERE g >= ? GROUP BY g ORDER BY g DESC", bas):
    K = "(SELECT id FROM kullanicilar WHERE substr(olusturma,1,10) = '%%s')" %% g
    def say(s):
        return q(s)[0][0]
    yas = (bugun - datetime.date.fromisoformat(g)).days
    def don(k):
        if yas < k:
            return "   -"
        return "%%4d" %% say("SELECT count(DISTINCT kullanici_id) FROM %%s e WHERE kullanici_id IN %%s AND gun = date('%%s', '+%%d day')" %% (ETKIN, K, g, k))
    s = [n, say("SELECT count(*) FROM kullanicilar WHERE substr(olusturma,1,10) = '%%s' AND %%s" %% (g, GIRISLI)),
         say("SELECT count(DISTINCT kullanici_id) FROM olaylar WHERE ad IN ('ogretici_bitti','ogretici_atlandi') AND kullanici_id IN " + K),
         say("SELECT count(DISTINCT kullanici_id) FROM olaylar WHERE ad = 'oyun_basladi' AND kullanici_id IN " + K),
         say("SELECT count(DISTINCT kullanici_id) FROM oyun_gecmisi WHERE kullanici_id IN " + K),
         say("SELECT count(DISTINCT kullanici_id) FROM oyun_gecmisi WHERE mod = 'online' AND kullanici_id IN " + K)]
    top = [a + b for a, b in zip(top, s)]
    print("%%-24s %%5d %%5d %%4d %%4d %%5d %%4d %%s %%s %%s" %% (g, *s, don(1), don(3), don(7)))
print("%%-24s %%5d %%5d %%4d %%4d %%5d %%4d" %% ("TOPLAM (%%d gun)" %% GUN, *top))
print()
print("GUNLUK                    etkin oyun_basladi oyun_bitti cevrimici_bitti")
for g, n in q("SELECT gun, count(DISTINCT kullanici_id) FROM %%s e WHERE gun >= ? GROUP BY gun ORDER BY gun DESC" %% ETKIN, bas):
    print("%%-24s %%6d %%12d %%10d %%15d" %% (g, n,
          q("SELECT count(*) FROM olaylar WHERE ad='oyun_basladi' AND substr(tarih,1,10)=?", g)[0][0],
          q("SELECT count(*) FROM oyun_gecmisi WHERE substr(tarih,1,10)=?", g)[0][0],
          q("SELECT count(*) FROM oyun_gecmisi WHERE mod='online' AND substr(tarih,1,10)=?", g)[0][0]))
print()
print("OLAYLAR (son %%d gun)            adet  kisi" %% GUN)
for ad, n, k in q("SELECT ad, count(*), count(DISTINCT kullanici_id) FROM olaylar WHERE substr(tarih,1,10) >= ? GROUP BY ad ORDER BY 2 DESC LIMIT 40", bas):
    print("%%-28s %%6d %%5d" %% (ad, n, k))
''' % GUN

sifre = open(r"C:\HomeAssistant\proxmox.txt", encoding="utf-8").read().strip().splitlines()[-1].strip()
c = paramiko.SSHClient()
c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
c.connect("192.168.1.50", username="root", password=sifre, timeout=15)
k = "pct exec 102 -- python3 -c \"import base64;exec(base64.b64decode('%s').decode())\"" % base64.b64encode(IC.encode()).decode()
_, o, e = c.exec_command(k, timeout=60)
print(o.read().decode("utf-8", "replace"))
h = e.read().decode("utf-8", "replace").strip()
if h:
    print("HATA:", h[-1500:])
