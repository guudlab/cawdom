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

## Bölüm 2 canavarları (assets/characters)

| Dosya | Kaynak model | Paket | Yapımcı |
|---|---|---|---|
| enemies/enemy_bat/enemy_bat.fbx (+ _texture.png) | Bat | Cute Animated Monsters (Ağustos 2020) | Quaternius |
| bosses/boss_fog_beast/boss_fog_beast.fbx (+ _texture.png) | Cthulhu | Cute Animated Monsters (Ağustos 2020) | Quaternius |
| enemies/enemy_slime/enemy_slime.fbx | Slime | Animated Monster Pack | Quaternius |

İndirme: opengameart.org/sites/default/files/cute_animated_monsters_-_aug_2020.zip ve
opengameart.org/sites/default/files/Animated%20Monster%20Pack%20by%20%40Quaternius.zip
(sayfalarında lisans CC0; 2026-12-04'te kontrol edildi). Değişiklik: doku 512 px'e
küçültüldü; boy ve yön sahne dosyasında ayarlanır. Bossun portresi
tools/render_portraits.gd ile modelden üretildi.

## Bölüm 3 canavarları (assets/characters)

| Dosya | Kaynak model | Paket | Yapımcı |
|---|---|---|---|
| enemies/enemy_skeleton/enemy_skeleton.fbx | Skeleton | Animated Monster Pack | Quaternius |
| enemies/enemy_ghost/enemy_ghost.fbx (+ _texture.png) | Ghost | Cute Animated Monsters (Ağustos 2020) | Quaternius |
| bosses/boss_yeti/boss_yeti.fbx (+ _texture.png) | Yeti | Cute Animated Monsters (Ağustos 2020) | Quaternius |

İndirme ve lisans: bölüm 2 canavarlarıyla aynı paketler (CC0). Değişiklik yok; boy ve
yön sahne dosyasında ayarlanır. Bossun portresi tools/render_portraits.gd ile üretildi.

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

## Bölüm 4 canavarları (assets/characters)

| Dosya | Kaynak model | Paket | Yapımcı |
|---|---|---|---|
| enemies/enemy_imp/enemy_imp.fbx (+ _texture.png) | Demon | Cute Animated Monsters (Ağustos 2020) | Quaternius |
| enemies/enemy_flame_skull/enemy_flame_skull.fbx (+ _texture.png) | Skull | Cute Animated Monsters (Ağustos 2020) | Quaternius |
| bosses/boss_ash_dragon/boss_ash_dragon.fbx | Dragon | Animated Monster Pack | Quaternius |

İndirme ve lisans: bölüm 2 canavarlarıyla aynı paketler (CC0). Dokular 512 px'e
küçültüldü; boy, yön ve ton sahne dosyasında ayarlanır. Bossun portresi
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

## Bölüm 5 ve 6 canavarları (assets/characters)

Hepsi CC0 1.0, Quaternius "Cute Animated Monsters" (Ağustos 2020), indirme:
opengameart.org/sites/default/files/cute_animated_monsters_-_aug_2020.zip (bölüm 2 ile
aynı paket). Değişiklik: doku 512 px'e küçültüldü. Boss portreleri
tools/render_portraits.gd ile modelden üretildi.

| Dosya | Paketteki model |
|---|---|
| enemies/enemy_cactus/enemy_cactus.fbx (+ _texture.png) | Cactus |
| enemies/enemy_crab/enemy_crab.fbx (+ _texture.png) | Crab |
| enemies/enemy_mushroom/enemy_mushroom.fbx (+ _texture.png) | Mushroom |
| enemies/enemy_bee/enemy_bee.fbx (+ _texture.png) | Bee |
| bosses/boss_cyclops/boss_cyclops.fbx (+ _texture.png) | Cyclops |
| bosses/boss_old_root/boss_old_root.fbx (+ _texture.png) | Tree |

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
