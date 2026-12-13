# Ücretsiz (CC0) asset kaynakları

Bu modeller CC0 1.0 (Public Domain) lisanslıdır: ticari kullanım serbest, isim
vermek zorunlu değil (yine de teşekkür olarak burada listeleniyor).
Lisans: https://creativecommons.org/publicdomain/zero/1.0/

| Dosya | Kaynak model | Paket | Yapımcı |
|---|---|---|---|
| environment/env_tent_a.glb | tent_detailedOpen | Nature Kit 2.1 | Kenney (kenney.nl) |
| environment/env_log_stack_a.glb | log_stack | Nature Kit 2.1 | Kenney |
| environment/env_ruin_pillar_a.glb | statue_column | Nature Kit 2.1 | Kenney |
| environment/env_ruin_pillar_b.glb | statue_columnDamaged | Nature Kit 2.1 | Kenney |
| props/prop_campfire_stones.glb | campfire_stones | Nature Kit 2.1 | Kenney |
| props/prop_campfire_logs.glb | campfire_logs | Nature Kit 2.1 | Kenney |
| props/prop_signpost_a.glb | sign | Nature Kit 2.1 | Kenney |
| props/prop_barrel.glb | Barrel | Fantasy Props MegaKit (Standard) | Quaternius (quaternius.com) |
| props/prop_crate_a.glb | Crate_Wooden | Fantasy Props MegaKit (Standard) | Quaternius |

## Düşman modelleri (assets/characters/um)

Hepsi CC0 1.0, Quaternius "Ultimate Monsters" (50 animasyonlu canavar), quaternius.com
üzerinden bağlanan Google Drive klasöründen glTF olarak indirildi (2026-12-05; lisans
dosyası pakette, CC0). Değişiklik: tools/gltf_to_glb.py ile .glb'ye çevrildi ve
ortak doku (atlas_monsters.png) ayrı dosyaya alındı; boy ve yön sahne dosyasında
ayarlanır. Boss portreleri tools/render_portraits.gd ile modelden üretildi.

| Dosya | Paketteki model | Oyundaki düşman |
|---|---|---|
| flying_glub.glb | Flying/Glub | Sis Kabarcığı (bölüm 2) |
| big_frog.glb | Big/Frog | Zehir Kurbağası (bölüm 2) |
| big_fish.glb | Big/Fish | Sis Canavarı (bölüm 2 bossu) |
| big_orc_skull.glb | Big/Orc_Skull | Kafatası Ork (bölüm 3) |
| flying_ghost.glb | Flying/Ghost | Buz Hayaleti (bölüm 3) |
| big_yeti.glb | Big/Yeti | Buz Devi (bölüm 3 bossu) |
| big_demon.glb | Big/Demon | Kor İblisi (bölüm 4) |
| flying_ghost_skull.glb | Flying/Ghost_Skull | Alev Kafatası (bölüm 4) |
| big_cactoro.glb | Big/Cactoro | Sombrerolu Kaktüs (bölüm 5) |
| big_dino.glb | Big/Dino | Kum Kertenkelesi (bölüm 5) |
| big_tribal.glb | Big/Tribal | Totem Şefi (bölüm 5 bossu) |
| blob_mushnub_evolved.glb | Blob/Mushnub_Evolved | Dikenli Mantar (bölüm 6) |
| flying_armabee.glb | Flying/Armabee | Zırhlı Arı (bölüm 6) |
| big_mushroomking.glb | Big/MushroomKing | Mantar Kral (bölüm 6 bossu) |
| big_alien.glb | Big/Alien | Uzaylı Gözcü (bölüm 7) |
| flying_squidle.glb | Flying/Squidle | Yıldız Mürekkepçisi (bölüm 7) |
| flying_goleling_evolved.glb | Flying/Goleling_Evolved | Yıldız Kralı (bölüm 7 bossu) |
| big_bluedemon.glb | Big/BlueDemon | Buz İblisi (bölüm 8) |
| flying_pigeon.glb | Flying/Pigeon | Zirve Güvercini (bölüm 8) |
| flying_alpaking_evolved.glb | Flying/Alpaking_Evolved | Zirve Hükümdarı (bölüm 8 bossu) |
| big_bunny.glb | Big/Bunny | Lanetli Tavşan (bölüm 9) |
| big_monkroose.glb | Big/Monkroose | Kudurmuş Gelincik (bölüm 9) |
| big_orc.glb | Big/Orc | Çiftlik Ağası (bölüm 9 bossu) |
| big_ninja.glb | Big/Ninja | Gölge Ninja (bölüm 10) |
| flying_hywirl.glb | Flying/Hywirl | Fırtına Ruhu (bölüm 10) |
| flying_dragon_evolved.glb | Flying/Dragon_Evolved | Altın Ejder (bölüm 10 bossu) |

## Bölüm 3 haritası (assets/environment/frost)

| Dosya | Kaynak model | Paket | Yapımcı |
|---|---|---|---|
| env_frost_pine_a.gltf / _b.gltf | Pine_1 / Pine_4 | Stylized Nature MegaKit (Standard) | Quaternius |
| env_frost_rock_a.gltf / _b.gltf | Rock_Medium_1 / Rock_Medium_3 | Stylized Nature MegaKit (Standard) | Quaternius |
| env_frost_grass.gltf | Grass_Wispy_Short | Stylized Nature MegaKit (Standard) | Quaternius |
| env_frost_pebble.gltf | Pebble_Round_1 | Stylized Nature MegaKit (Standard) | Quaternius |

Değişiklik: dokular 512 px'e küçültüldü, soluklaştırılıp beyaz-maviye çekildi (karlı
görünüm), normal haritaları atıldı. Kar ve buz zemin dokuları (ground/frost_*.png)
tools/gen_ground.py ile üretildi.

## Bölüm 4 bossu (assets/characters)

| Dosya | Kaynak model | Paket | Yapımcı |
|---|---|---|---|
| bosses/boss_ash_dragon/boss_ash_dragon.fbx | Dragon | Animated Monster Pack | Quaternius |

İndirme: opengameart.org/sites/default/files/Animated%20Monster%20Pack%20by%20%40Quaternius.zip
(CC0). Boy, yön ve ton sahne dosyasında ayarlanır. Bossun portresi
tools/render_portraits.gd ile üretildi.

## Bölüm 4 haritası (assets/environment/canyon)

| Dosya | Kaynak model | Paket | Yapımcı |
|---|---|---|---|
| env_canyon_rock_tallA/B/C.glb | rock_tallA / rock_tallB / rock_tallC | Nature Kit 2.1 | Kenney |
| env_canyon_rock_largeB.glb | rock_largeB | Nature Kit 2.1 | Kenney |
| env_canyon_cliff_large_rock.glb, env_canyon_cliff_block_rock.glb | cliff_large_rock / cliff_block_rock | Nature Kit 2.1 | Kenney |
| env_canyon_pebble.glb | rock_smallA | Nature Kit 2.1 | Kenney |
| env_canyon_bridge.glb | bridge_stone | Nature Kit 2.1 | Kenney |

Değişiklik: tools/glb_recolor.py ile renkleri kızıl bazalt ve kül tonlarına çekildi.
Lav (lava.gdshader) ve kül zemin dokuları (ground/canyon_*.png) projede üretildi
(tools/gen_ground.py canyon).

## Bölüm 5 ve 6 haritaları (assets/environment/desert, grove)

Kenney Nature Kit 2.1 (CC0 1.0), renkleri tools/glb_recolor.py ile kum ve mor tonlarına
çekildi: env_desert_palm_a/b/c, cactus_tall/short, statue_head, wall, rock_a, cliff_a-d,
pebble; env_grove_mushroom_a/b/c/group, stone_a/b, rock. Koru duvarlarında ve dev
mantarlarda bataklığın Quaternius Stylized Nature MegaKit mantarları da kullanılır.
Zemin dokuları (ground/desert_*.png, ground/grove_*.png) tools/gen_ground.py desert ile
üretildi.

## Bölüm 2 haritası (assets/environment/marsh)

| Dosya | Kaynak model | Paket | Yapımcı |
|---|---|---|---|
| env_marsh_deadtree_a.gltf / _b.gltf | DeadTree_1 / DeadTree_3 | Stylized Nature MegaKit (Standard) | Quaternius |
| env_marsh_rock_a.gltf / _b.gltf | Rock_Medium_1 / Rock_Medium_2 | Stylized Nature MegaKit (Standard) | Quaternius |
| env_marsh_reeds.gltf | Grass_Wispy_Tall | Stylized Nature MegaKit (Standard) | Quaternius |
| env_marsh_fern.gltf | Fern_1 | Stylized Nature MegaKit (Standard) | Quaternius |
| env_marsh_plant.gltf | Plant_7 | Stylized Nature MegaKit (Standard) | Quaternius |
| env_marsh_mushroom.gltf / env_marsh_shelf_mushroom.gltf | Mushroom_Common / Mushroom_Laetiporus | Stylized Nature MegaKit (Standard) | Quaternius |

İndirme: opengameart.org/content/stylized-nature-megakit (paketteki License_Standard.txt
CC0 1.0 diyor; 2026-12-04'te kontrol edildi). Değişiklik: dokular 512 px'e küçültüldü,
normal haritaları atıldı. Bataklık zemin dokuları (ground/marsh_*.png) tools/gen_ground.py
ile üretildi.

İndirme (çevre ve eşyalar): opengameart.org/content/nature-kit, opengameart.org/content/fantasy-props-megakit
(her paketin içindeki License dosyası CC0 diyor; 2026-12-03'te kontrol edildi).

Değişiklikler: boy 1 birime ve pivot tabana alındı, doku 512 px'e küçültüldü,
materyal matlaştırıldı. Kenney renkleri oyunun paletine çekildi (çadır lacivert,
ahşap sıcak kahve, taş sıcak gri).

## Arayüz görselleri (assets/ui)

Hepsi CC0 1.0. Yalnızca CC0 ya da açıkça ticari kullanıma izin veren lisanslı görsel eklenir.

| Dosyalar | Kaynak | Yazar | Lisans | İndirme |
|---|---|---|---|---|
| `items/sword.png`, `bow.png`, `armor_leather.png`, `necklace.png`, `crystal_green.png`, `mineral.png`, `crown.png`, `coin.png`, `chest.png`, `pouch.png`, `backpack.png` | Ultimate RPG Items Pack (Aug 2019), pakette hazır gelen `Icons/` render'ları (Sword, Bow_Wooden, Armor_Leather, Necklace1, Crystal3, Mineral, Crown, Coin, Chest_Closed, Pouch, Backpack). Kırpıldı, 192 px kareye küçültüldü. | Quaternius | CC0 1.0 | https://quaternius.com/packs/ultimaterpgitems.html (yazarın OpenGameArt kopyası: https://opengameart.org/content/low-poly-rpg-pack) |
| `items/axe.png`, `sword_big.png`, `bow_golden.png`, `arrow_golden.png`, `book_red.png`, `book_teal.png`, `armor_metal.png`, `armor_black.png`, `armor_golden.png`, `ring.png`, `necklace_heart.png`, `snowflake.png`, `heart.png`, `star.png` | Ultimate RPG Items Pack (Aug 2019), pakette hazır gelen `Icons/` render'ları (Axe_Double, Sword_Big, Bow_Golden, Arrow_Golden, Book*_Closed, Armor_Metal, Armor_Black, Armor_Golden, Ring*, Necklace*, Snowflake*, Heart, Star). Kırpıldı, 192 px kareye küçültüldü. Ekipman penceresindeki yeni eşyalar ve özellik ikonları. | Quaternius | CC0 1.0 | https://opengameart.org/content/low-poly-rpg-pack (paketteki License.txt CC0 1.0 diyor; 2026-12-04'te kontrol edildi) |
| `items/staff.png` | RPG Pack, `Staff.obj` modeli. Godot'ta renklendirilip (ahşap + kor taşı) render edildi. | Quaternius | CC0 1.0 | https://quaternius.com/packs/rpg.html (OpenGameArt: https://opengameart.org/content/lowpoly-rpg) |
| `kenney/sound.png`, `music.png`, `haptics.png`, `effects.png`, `companion.png`, `stats.png`, `person.png`, `gear.png` | Game Icons, `PNG/White/2x` (audioOn, musicOn, phone, star, multiplayer, signal3, singleplayer, gear) | Kenney (kenney.nl) | CC0 1.0 | https://kenney.nl/assets/game-icons |

| `rewards/reward_gold.png`, `reward_level.png`, `reward_crown_shard.png`, `reward_chest_open.png`, `reward_chest_gold.png` | Ultimate RPG Items Pack (Aug 2019), `Icons/` render'ları: Coin + Coin_Star (üst üste dizilip altın yığını yapıldı), Star, Crown2 (ikiye kırılıp "taç parçası" yapıldı), Chest_Open, Chest_Ingots. Renkleri oyunun altınına çekildi, kalın mürekkep (#2b1d44) dış çizgi eklendi, 256 px kareye küçültüldü. Sonuç ekranının ödül kartlarında ve yıldızlarında kullanılır. | Quaternius | CC0 1.0 | https://opengameart.org/content/low-poly-rpg-pack (paketteki License.txt CC0 1.0 diyor; 2026-12-04'te kontrol edildi) |
| `rewards/star_gold.png`, `rewards/star_empty.png` | 12 Stars Asset Pack, `color_star_6.png`. Mürekkep dış çizgi eklendi, 256 px'e küçültüldü; boş yıldız aynı görselin koyu, mavimsi hali. Sonuç ekranındaki av yıldızları. | Matriax | CC0 1.0 | https://opengameart.org/content/12-stars-asset-pack (sayfadaki lisans CC0; 2026-12-04'te kontrol edildi) |

Aynı kaynaklarda işimize yarayabilecek, henüz eklenmemiş CC0 paketler: Kenney UI Pack
Adventure (parşömen/ahşap panel ve kurdeleler), Kenney Fantasy UI Borders, Quaternius
Medieval Weapons Pack (kılıç, yay, kalkan modelleri).

## Karga Kulesi tepesi (assets/environment/abyss)

| Dosya | Kaynak model | Paket | Yapımcı |
|---|---|---|---|
| env_abyss_*.glb (mezar taşları, dikilitaş, mahzen, sunak, tabut, sütun, ateş sepeti, demir parmaklık, kuru çam, haçlı sütun, mum, fener, moloz, kaya, mezar) | aynı adlı modeller (ör. `gravestone-cross.glb` -> `env_abyss_gravestone_cross.glb`) | Graveyard Kit 5.0 | Kenney |

İndirme: opengameart.org/content/graveyard-kit (paketteki License.txt CC0 1.0 diyor; 2026-12-06'da
kontrol edildi, kopyası abyss/License-Kenney-Graveyard-Kit.txt). Değişiklik yok; renkler oyunda
MapScenery'de koyu mor/kızıla çekilir. Kemik, kafatası, iskelet, ateş ve çağırma çemberi Godot'nun
ilkel şekilleriyle kodda çizilir (model dosyası yok).

## Krallık adası (assets/kingdom)

Hepsi CC0 1.0, KayKit "Medieval Hexagon Pack 1.0" (Kay Lousberg, kaylousberg.com),
github.com/KayKit-Game-Assets/KayKit-Medieval-Hexagon-Pack-1.0 adresinden glTF olarak
alındı (2026-12-06; LICENSE.txt CC0). Paketteki modellerin hepsi aynı renk dokusunu
(hexagons_medieval.png) kullanır, tek kopya tutuluyor. Değişiklik: dokudaki sarı-yeşil
çimen tonları daha doğal bir yeşile çekildi. Ada üstündeki çimen öbekleri ve çiçekler
oyunun doğa paketinden (environment/env_grass_tuft_a, env_flowers_a).

| Oyundaki yer | Paketteki model |
|---|---|
| Kale (Sv 1-2 / Sv 3+) | building_tower_A_blue / building_castle_blue |
| Altın Madeni | building_mine_yellow |
| Demirci | building_blacksmith_blue |
| Avcı Kampı | building_archeryrange_green |
| Kütüphane | building_church_red |
| Karga Yuvası | building_tower_B_blue |
| Boş arsa, inşaat, iskele | building_dirt, building_stage_A, building_scaffolding |
| Köy süsleri | building_windmill_yellow, building_home_A_blue, building_home_B_red, building_tavern_green, building_well_blue, flag_blue |
| Kıyı ve su süsleri | hex_coast_A, waterlily_A, waterplant_A |
| Serpilen süsler | tree_single_A/B, rock_single_A/B/C, hill_single_A |
| Doğa | hex_grass, mountain_A_grass_trees, mountain_B_grass, trees_A_large/medium/small, trees_B_medium/small, hills_A_trees, hills_B_trees, cloud_big, cloud_small |

## Pencere resimleri (assets/ui/art)

Sezon Yolu, Karga Kulesi ve Kahramanlar pencerelerindeki 3B görünümlü resimler.
Hepsi CC0 1.0, Kay Lousberg (kaylousberg.com) paketlerindeki modellerden
`tools/render_ui_art.gd` ile PNG olarak üretildi (2026-12-06); modeller depoya
girmez. Paketler: github.com/KayKit-Game-Assets/KayKit-Medieval-Hexagon-Pack-1.0
ve github.com/KayKit-Game-Assets/KayKit-Dungeon-Remastered-1.0.

| Dosya | Kaynak model | Paket |
|---|---|---|
| tower_floor.png | building_tower_base_blue (enine genişletildi) | KayKit Medieval Hexagon Pack |
| tower_ground.png | hex_grass, tree_single_A/B, rock_single_B/D | KayKit Medieval Hexagon Pack |
| road.png | hex_road_A (yan yana döşenir) | KayKit Medieval Hexagon Pack |
| pedestal.png | hex_grass | KayKit Medieval Hexagon Pack |
| cloud_a.png, cloud_b.png | cloud_big, cloud_small | KayKit Medieval Hexagon Pack |
| medal_gold.png, medal_stone.png | coin (taş olanı griye çevrildi) | KayKit Dungeon Remastered |
| banner_blue/green/red/yellow.png | banner_shield_* | KayKit Dungeon Remastered |
| crest.png | sword_shield_gold | KayKit Dungeon Remastered |

## Düğme simgeleri (assets/ui/buttons)

Düğmelerin üstündeki kabartmalı simgeler ("Altın Mine" seti) yeni bir kaynak
değildir: depodaki kendi SVG simgelerimizden (assets/ui/icons)
`tools/make_button_art.py` ile kabartılır. İfade çarkındaki kılıç ve kalp,
yukarıda sayılan CC0 resimlerden (assets/ui/items) aynı betikle üretilir.

## Sezon Yolu kasaba yolu (assets/season_road)

Hepsi CC0 1.0. Yol, çimen, su ve teraslar kodla çizilir (ui/lobby/season_road.gd).

| Dosya | Paket |
|---|---|
| fountain-round, stall-red, stall-green, stall-bench, cart, cart-high, lantern, tree-high-round, tree-high, tree, tree-crooked, hedge, hedge-large, wall-arch, banner-red, banner-green, fence (.glb) + Textures/colormap.png | Kenney Fantasy Town Kit (kenney.nl/assets/fantasy-town-kit) |
| bush, bench, streetlight (.gltf/.bin) + citybits_texture.png | KayKit City Builder Bits 1.0 (github.com/KayKit-Game-Assets/KayKit-City-Builder-Bits-1.0) |
| assets/ui/icons/tutorial_hand.png (backhand index pointing up, 3D, Medium-Light) | Microsoft Fluent Emoji (github.com/microsoft/fluentui-emoji), **MIT** lisansı: Copyright (c) Microsoft Corporation; tam metin: assets/ui/icons/LICENSE-fluent-emoji.txt |

Yeni para resimleri (assets/ui/rewards/reward_gem.png, reward_feather.png,
reward_level_point.png) bizimdir: `tools/render_currency_art.gd` kodla kurulan
alçak poligon modellerden üretir.

## Kahramanlar: Toygar (Barbar) ve Saksağan (Gölge)

CC0 1.0, Kay Lousberg (kaylousberg.com). `tools/kaykit_hero.py` ile çevrildi:
yalnızca oyunun kullandığı 9 klip kalır ve yeniden adlandırılır, kullanılmayan
silahların ağları çıkarılır, boy 1,6 m'ye indirilir; Gölge'nin dokusu laciverde
boyanır (ayarlar tools/anim_spec/kaykit_toygar.json, kaykit_saksagan.json).

| Dosya | Kaynak |
|---|---|
| assets/characters/heroes/hero_barbarian/hero_barbarian.glb (Barbarian.glb) | KayKit Character Pack: Adventurers 1.0 (github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0) |
| assets/characters/heroes/hero_shadow/hero_shadow.glb (Rogue_Hooded.glb, rengi değişti) | KayKit Character Pack: Adventurers 1.0 |
| assets/ui/portraits/hero_barbarian*.png, hero_shadow*.png | Bu modellerden `tools/render_portraits.gd` ile çizildi |

## Kapışma siperleri (assets/environment/cover)

CC0 1.0, Kay Lousberg "KayKit : Dungeon Remastered (1.0)" (kaylousberg.com),
github.com/KayKit-Game-Assets/KayKit-Dungeon-Remastered-1.0,
`addons/kaykit_dungeon_remastered/Assets/gltf/` klasöründen olduğu gibi alındı
(2026-12-13). Oyunda 0,5 ölçekte kullanılır ve kum rengine boyanır
(MapScenery.SAND_STONE). Çöl haritasındaki yıkık duvar (RUIN_WALL) da artık
`env_cover_wall_cracked.glb`.

| Dosya | Paketteki model |
|---|---|
| environment/cover/env_cover_wall.glb | wall |
| environment/cover/env_cover_wall_broken.glb | wall_broken |
| environment/cover/env_cover_wall_cracked.glb | wall_cracked |
| environment/cover/env_cover_pillar.glb | pillar |
| environment/cover/env_cover_barrier.glb | barrier |
| environment/cover/env_cover_crates_stacked.glb | crates_stacked |
