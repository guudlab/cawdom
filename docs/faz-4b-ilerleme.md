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

## Parça 2: oda kodu ve 2v2

- `core/room_code.gd`: oda kuran cihazın Wi-Fi adresi kısa koda çevrilir (192.168.x.y için 4
  karakter, 10.x / 172.16-31.x için 5, diğerleri 7). Kod bir sunucuya sorulmaz, adresin kendisidir;
  bu yüzden yalnızca aynı ağda (Wi-Fi ya da telefonun kişisel erişim noktası) çalışır. Karışan
  karakterler (I, O, 0, 1) yok. Katıl kutusu kodu da adresi de kabul eder.
- Oda sahibinin ekranında sağ üstte "ODA K7QM" görünür; menüde de kod yazar.
- Lobide "Dost Düellosu" artık 1v1 ve 2v2 seçtirir (`--duel-size=2`). Boş yerlere bot gelir:
  tek başına 2v2'de yanına "Yoldaş", karşına 2 "Rakip Bot". Arkadaş katılınca bir bot ona yer açar;
  birden çok gerçek oyuncu varken botların adı tarafsız "Bot" olur. Botlar yalnızca kendi
  takımındaki oyuncuyu izler. 1v1 odası 2 kişiyle, 2v2 odası 4 kişiyle dolar; fazlası reddedilir.
- Skor tahtası 2v2'de "BİZ n · süre · n RAKİP" yazar.
- Test: `tools/duel_check.py --size 2` (4 bot istemci, gecikmeli) ve `--solo --size 2`. CI'da.

## Parça 3: düello haritası

- `ArenaMap.DUEL_OBSTACLES`: düello için merkeze göre nokta simetrik yerleşim (orta kaya, yan
  kayalar, üslerin önünde sandık ve fıçı siperleri, kanatlarda kütük ve gövde, kenarda sütunlar).
  İki takım aynı siperleri görür. Av haritasının kulübe ve kampı düelloda engel değildir.
- Hangi yerleşimin geçerli olduğu oda moduna bağlı (`ArenaMap.use_duel`): sunucuda oda açılırken,
  istemcide `DuelDirector.enabled` eşitlenince ayarlanır; oda kapanınca av haritasına dönülür.
  Sunucu ve istemci tahmini aynı listeyi kullanır. `MapScenery` yerleşim değişince engelleri
  yeniden kurar.
- Henüz zemin ve dekor av haritasıyla aynı (yol, çim); düelloya özel zemin yok.

## Henüz yok (bilerek)

- Oyuncudan oyuncuya vuruşta gecikme telafisi (lag compensation).
- Lig tavanlı güç (Faz 4C'de, sıralı arenayla); dost düellosunda güç olduğu gibi geçer.
- İnternet üzerinden oda kodu: hosting ister (yerel ağ kodu hazır).
- 2v2'de takım seçimi: arkadaş boş yuvanın takımına girer, seçemez.
- 2v2 bilgisayarda 4 bot istemciyle doğrulandı, 4 telefonla denenmedi.
