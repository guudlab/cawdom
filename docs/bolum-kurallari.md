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
