# Faz 4B: Dost Düellosu, ilerleme

Kaan, mimari öneri #3'ü (aynı sunucuda Av ve Düello modu) 3 Aralık 2026'da onayladı.

## Parça 1: bota karşı 1v1 ve yerel ağda düello

- `core/duel_rules.gd` + `data/duel.json`: takım yuvanın tek/çift olmasından (0+2, 1+3), 3 dk maç,
  3 sn geri sayım, 4 sn sonra kendi tarafında yeniden doğma, 1,5 sn doğuş koruması, takım içi hasar
  yok, kaldırma yok, en çok yere düşüren kazanır (eşitlik berabere). Sayılar PLACEHOLDER.
- `server/duel_director.gd`: sunucuda durum makinesi, skor, yeniden doğma, "Tekrar oyna".
  `enabled`, `phase`, skor ve süre istemcilere eşitlenir.
- Oda düello modunda açılırsa (`Session.duel`, lobide "Dost Düellosu" ya da `--duel`) av, düşmanlar
  ve kaldırma çalışmaz.
- Oyuncudan oyuncuya hasar `CombatServer` içinde: hedef listesi `Player.hostile_targets()`
  (düşmanlar + dövüş sürerken rakip oyuncular). Hasar `damage_scale` (0,6) ile ölçeklenir.
  Kaçınma ve doğuş koruması vuruşu boşa çıkarır. Element etkileri oyunculara işlemez.
- Tek başına düelloda boş yuvaya "Rakip Bot" gelir (yoldaş yapay zekâsı rakibi hedefler).
  Aynı Wi-Fi'daki arkadaş adresle katılırsa bot çıkar.
- Arayüz: üstte "SEN n · süre · n RAKİP", geri sayım, yere düşünce bildirim, maç sonunda
  "Kazandın / Kaybettin / Berabere" ile "Tekrar oyna" ve "Lobiye dön". Rakibin halkası kırmızı.
- Test: `tools/duel_check.py` (sunucu + 2 bot istemci, gecikmeli de) ve `--solo` (rakip bot). CI'da.

## Henüz yok (bilerek)

- Küçük simetrik düello haritası: şimdilik av haritası kullanılıyor.
- Oyuncudan oyuncuya vuruşta gecikme telafisi (lag compensation).
- Lig tavanlı güç (Faz 4C'de, sıralı arenayla); dost düellosunda güç olduğu gibi geçer.
- Kısa oda kodu: yerel ağda şimdilik adresle katılınıyor; internet üzerinden oda kodu hosting ister.
- 2v2 kodda hazır (4 yuva, çift/tek takım) ama 4 cihazla denenmedi.
