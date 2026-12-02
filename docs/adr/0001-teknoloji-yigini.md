# ADR 0001 – Teknoloji yığını

Tarih: 2 Aralık 2026 · Durum: Kabul edildi

## Karar

| Katman | Seçim |
| --- | --- |
| Motor | Godot 4.7, Compatibility renderer |
| Dil | Statik tipli GDScript |
| Gerçek zamanlı ağ | Godot multiplayer API (ENet, UDP) + netfox |
| Oyun sunucusu | Headless Godot dedicated server, oda başına bir süreç |
| Backend | Nakama + PostgreSQL (Faz 1'de kurulacak) |
| Test | GUT birim testleri + headless ağ doğrulaması |

## Gerekçe

- **Godot:** Proje sahibinin kararı. Lisans ücreti ve gelir eşiği yok; sahneler
  ve proje dosyaları düz metin; headless sunucu build'i hafif.
- **Compatibility renderer:** Düşük ve orta segment Android cihazlarda en geniş
  destek.
- **GDScript:** Mobil dışa aktarımda en sorunsuz yol. Sunucu ve istemci aynı
  kural kodunu çalıştırır.
- **netfox:** Godot'da sunucu otoriter aksiyon oyunu için client-side
  prediction ve rollback sağlayan en olgun açık kaynak eklenti.
- **Dedicated server:** Oyunculardan biri sunucu olursa hasarı ve ödülü
  değiştirebilir; kritik veriler istemciye bırakılmaz.

## Bilinen bedeller

- netfox bir topluluk projesidir; sürümü depoda sabitlenmiştir (v1.49.12).
  Yetersiz kalırsa yedek plan yalnızca oyuncu hareketini kapsayan kendi
  prediction katmanımızdır. Oyun kuralları `core/` içinde netfox'tan bağımsız
  durduğu için bu geçiş sınırlı kalır.
- Mobil servisler (satın alma, Google ve Apple ile giriş, analitik) için resmî
  SDK yoktur; Faz 1'de erken denenecektir.

## netfox ile öğrenilen kurallar

- Karakterin sahibi sunucudur; yalnızca `Input` düğümünün sahibi oyuncudur.
- Geri sarılabilir durum yalnızca `_rollback_tick` içinde değiştirilir.
- Sunucuya ait eşitlenen durum (ör. düşman canı) yalnızca tick içinde
  değiştirilir. Tick döngüsü dışında yapılan değişikliği netfox bir sonraki
  geri yüklemede siler. Bu yüzden isabetler rollback sırasında hesaplanır ve
  bir sonraki tick'in başında uygulanır (`server/combat_server.gd`).
- Girdiler diğer oyunculara yayınlanmaz (`enable_input_broadcast=false`);
  trafiği ve hile yüzeyini küçültür.
