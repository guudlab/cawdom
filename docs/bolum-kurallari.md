# Bölüm kuralları

Kaan (2026-12-13): "Her bölüm aynı, sadece grafikler ve canavarlar değişiyor."
Bazı bölümler dalgaları temizlemenin yanında kendi hedefini taşır.

## Nasıl çalışır

- `game/data/chapters.json`: bölümün isteğe bağlı `"rule"` alanı. Alan yoksa
  bölüm her zamanki gibi oynanır.
- `core/chapter_rules.gd` (`ChapterRules`): verinin saf okuyucuları, birim testli
  (`tests/unit/test_chapter_rules.gd`).
- `server/chapter_rule_director.gd` (`ChapterRuleDirector`, `main.tscn`): kuralı
  sunucuda yürütür, durumunu eşitler (StateSynchronizer). `HuntDirector` yalnızca
  birkaç yerde sorar: dalga başladı, dövüş tick'i, av sıfırlandı, dalgayı
  bekleten kural hedefi var mı.
- Arayüz: `ui/hud/objective_card.gd` sol ortadaki hedef kartı
  (`ChapterRuleDirector.objective()`), `WorldOverlay` baş üstü göstergeleri
  (`ChapterRuleDirector.plates()`).
- Kule, Günün Avı, Eğitim Avı ve düelloda kural yoktur.
- Sayılar PLACEHOLDER; telefonda denendikten sonra ayarlanır.

## Yuva kır (Bölüm 6, Çürük Koru)

```json
"rule": {"type": "nests", "nests": [[-17, -5], [17, -5], [0, -8]],
         "names": ["Batı odası", "Doğu odası", "Koru'nun ortası"],
         "nest_health": 300, "spawn_seconds": 6, "spawn_count": 2,
         "max_alive": 6, "kinds": ["mushroom", "bee", "bee"]}
```

- Dalga verisinde `"nest": sıra`: o dalganın canavarlarını yuva doğurur (dalgada
  başka canavar yazılmaz). Dalga, kapısına varılınca (`gate`) başlar ve yuvayı
  uyandırır.
- Yuva (`gameplay/enemies/rule_nest.gd`, `Enemy`) av başında uykudadır: görünür,
  hedef alınamaz. Uyanınca her `spawn_seconds`'ta `spawn_count` canavar doğurur;
  yuvanın canlı canavarı `max_alive`ı geçmez. Ek oyuncu canı ve sayıları artırır.
- Dalga, yuva kırılıp doğurduğu canavarlar ölünce biter. Üç yuva kırılınca boss
  dalgası gelir.
- Doğrulama: `tools/hunt_check.py --chapter 6` kırılan yuvaları (`rule_done`)
  ve istemcilerin kural durumunu (`rule_state`) denetler.

## Savun (Bölüm 5, Kum Harabeleri)

```json
"rule": {"type": "defend", "totem": [11, 11], "totem_health": 800,
         "totem_radius": 0.9, "share": 0.5, "damage_scale": 0.6}
```

- Vahada (iyileştiren alanın ortası) "Vaha Totemi". Canı ek oyuncuyla artar
  (`ChapterRules.scaled_health`), av başında dolar.
- Her dalgada sıradan düşmanların `share` kadarı (yarısı) oyuncu yerine totemin
  kenarına yürür (`ChapterRuleDirector.targets_for`) ve vurur. Vuruş toteme
  yetişirse totem `düşman vuruşu x bölüm zorluğu x kademe x damage_scale` kadar
  hasar alır. Boss toteme saldırmaz.
- Totem yıkılırsa av yenilgiyle biter (HuntDirector'a ayaktaki oyuncu 0 gider).
- Görsel: `gameplay/fx/rule_view.gd` (`RuleView.build_totem`, kodla kurulan oyma
  totem, süzülen ışık küresi, altın halka; yıkılınca devrilir). Toteme yürüyen
  düşmanların üstünde "Toteme yürüyor" etiketi (`totem_walkers` eşitlenir).
- Doğrulama: `hunt_check.py --chapter 5` totemin vurulduğunu (`rule_done`) ve
  totem canının istemcilerde aynı olduğunu denetler; av zaferle bitmeli.

## Fener yak (Bölüm 2, Sisli Bataklık)

```json
"rule": {"type": "lanterns", "lanterns": [[-8, -8], [8, -6], [7, 8.5], [-7, 6]],
         "light_radius": 1.5, "light_seconds": 2, "reveal_radius": 7, "sight_radius": 6}
```

- Harita koyu sisle kaplı. Sis yalnızca görüntüdür (`RuleView`, ekran örtüsü,
  CanvasLayer -1: dünyanın üstünde, arayüzün altında); sunucu mantığı değişmez.
- Sisin açık delikleri: her oyuncunun çevresi (`sight_radius`), fenerler (sönükken
  küçük, yandıkça `reveal_radius`'a büyür) ve saldırıya hazırlanan her düşmanın
  vuruş alanı. Böylece kırmızı uyarı alanları hiç gizlenmez.
- Ayaktaki bir oyuncu sönük fenerin `light_radius` yakınında `light_seconds`
  durunca fener yanar (ilerleme uzaklaşınca kalır, yanan fener sönmez). Fener
  kodla kurulur (`RuleView.build_lantern`); yerde yakma halkası ve dolan dilim.
- Dalgalar her zamanki gibi gelir. Boss dalgası bütün fenerler yanınca açılır
  (`ChapterRuleDirector.gate_open`); o zamana kadar "Fenerleri yak!" yazar. Dört
  fener yanınca sis kalkar.
- Av botu ve Yoldaş düşman yokken en yakın sönük fenere yürür (`bot_goal`).
- Doğrulama: `hunt_check.py --chapter 2` dört fenerin yandığını denetler.
