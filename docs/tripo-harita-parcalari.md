# Harita parçaları: Tripo üretim listesi

Tarih: 2026-12-03. Bu liste, orman haritasını ("Dikenli Koru") Tripo'da tek parça
yerine **modüler parçalar** halinde üretmek için hazırlandı. Parçaları Godot'da
dizip haritayı biz kuruyoruz; ışık, sis ve zemin dokusu Godot tarafında eklenir.
Böylece aynı setten birden fazla harita çıkar.

Kaynak kurallar: [Art Direction ve Tripo Asset Şartnamesi](https://claude.ai/artifact/479Lpbw1s2jKMDvUrQyxJL)
(palet, ölçek, bütçe). Bu dosya onun harita bölümünü genişletir.

---

## 1. Tripo'da hangi ayarı seçeceksin

Tripo'nun kendi dokümanlarına göre doğrulandı (kaynaklar en altta).

### Önemli: HD Model (H3.5) bu iş için fazla ağır

Tripo'nun dokümanına göre H3.5 **en az 20.000, en çok 5.000.000 yüz (face)**
üretir ve yalnızca triangle çıkarır. Senin ekranındaki kaydırıcı 5.000.000'da.
Bizim **tüm çevre** için sahne bütçemiz 60.000 triangle; tek bir ağaç bile
20.000 olursa haritada 3 ağaç ancak sığar. O yüzden harita parçalarında
**Akıllı Ağ** (Smart Mesh, Tripo'nun belgelerinde "P Series / Clean Topology")
kullanacağız. Tripo da bunu oyun motorları ve sabit proplar için öneriyor.

### Yol A (önerilen): Akıllı Ağ + Doku

**Adım 1: Modeli üret (Akıllı Ağ sekmesi)**

| Ayar | Seç | Neden |
|---|---|---|
| Üst sekme | **Akıllı Ağ** | Düşük poligonlu, temiz model. HD Model değil. |
| Model sürümü | **P2.0** | Daha kaliteli (P1.0 hızlı ama daha kaba). P2.0 ücretli planda; ücretsiz planda 2 deneme hakkı var. |
| Topoloji | **Triangle** (Üçgen) | Sabit proplar ve oyun motoru için. Quad sadece rig'lenecek karakterde. |
| Poligon sayısı | **Listedeki "Hedef tris" değeri** (500 ile 2.500 arası) | Tripo varsayılanı 5.000; bizim parçalar için fazla. En düşük değer 500. |
| Giriş | Metin (prompt) ya da görsel | Aşağıdaki promptları kullan. |
| Varyasyon sayısı | 2 ya da 4 | En temiz silüeti seç. |

Akıllı Ağ **dokusuz** (renksiz) model üretir. Renk için ikinci adım gerekir.

**Adım 2: Doku ver (modelin menüsünden "Texture")**

| Ayar | Seç | Neden |
|---|---|---|
| Doku (Texture) | **Açık** | Renk gerekli. |
| Doku kalitesi | **2K** | Biz zaten 512 px'e küçültüyoruz. 4K ve 8K sadece kredi yakar. |
| Aydınlatmayı kaldır | **Açık** | Modele gömülü gölge ve parlamayı siler. Godot'daki ışık doğru görünsün diye şart. |
| PBR | **Kapalı** | PBR normal, roughness ve metallic haritası ekler. Biz yalnızca renk haritası kullanıyoruz (GL Compatibility, mobil). |
| Prompt | Aynı parça promptu | Rengi sözcükle tarif et ("muted green", "warm brown"); hex kodu işe yaramaz. |

### Yol B (yedek): HD Model ile üretmek istersen

Akıllı Ağ sonucu çok kaba gelirse:

| Ayar | Seç |
|---|---|
| Üst sekme | HD Model |
| AI Model | H3.5 |
| Ultra Ağ (Mesh) Kalitesi | **Kapalı** (daha yoğun geometri verir; bize gereksiz, kredisi yüksek) |
| Doku | Açık |
| Doku kalitesi | **2K** |
| Aydınlatmayı kaldır | **Açık** |
| PBR | **Kapalı** |
| Poligon sayısı | **20.000** (kaydırıcının en solu; 5.000.000 değil) |
| Parçalar Halinde Üret | **Kapalı** |
| 8K Doku | **Kapalı** |

Sonra modeli **Retopo / Smart Low Poly** ile listedeki hedef tris'e indir, öyle
dışa aktar. 20.000'lik modeli olduğu gibi gönderme; oyuna girmez.

### Her iki yolda da

- **Parçalar Halinde Üret: Kapalı.** Bu, modeli ayrı parçalara böler; biz
  tek mesh, tek materyal istiyoruz (her ek materyal bir ek çizim çağrısı).
- **T-Pozu: Kapalı.** Sadece karakterler için.
- **Dışa aktarma: GLB.** Animasyon yok, rig yok.
- Her model için promptu dosyanın yanına `prompt.txt` olarak kaydet.
- Dosyaları `D:\github\crowzi\crowzi_assets\harita\` klasörüne, listedeki adla
  koy (ör. `env_tree_oak_a.glb`). Gerisini ben yapıyorum: ölçek, yön, doku
  küçültme, tris kontrolü.

---

## 2. Bütçe

- Kamera 26,6 m uzakta, 30° görüş açısı; ağaç bile ekranda küçük görünür.
  Fazla poligon gözle görülmez ama pil ve ısınma olarak hissedilir.
- **Tüm çevre için sahne bütçesi: 60.000 triangle** (art direction dokümanı).
- Tekrarlanan küçük parçalar (çim, çiçek, taş) Godot'da MultiMesh ile tek
  çizim çağrısında çizilir; yine de her biri ucuz olmalı.
- Tris sayısını Tripo'ya değil, Godot'daki ölçüme göre doğrularım.

---

## 3. Stil bloğu (her promptun sonuna aynen ekle)

```
Stylized cute fantasy game prop, chunky rounded shapes with soft bevels, slightly crooked handmade look, bold clear silhouette, flat matte hand-painted colors with soft gradients, no fine detail, no realistic textures, single solid object, flat base sitting on the ground, neutral even lighting, no baked shadows, mobile game asset.
```

Negatif prompt alanı varsa:

```
realistic, photorealistic, high detail, thin fingers, hair strands, chains, lace, floating parts, transparent parts, glass, text, logo, gore, blood, dark shadows, noisy texture
```

Renk kuralları: proplar orta doygunlukta, zemin en soluk. Kırmızı yok
(mercan kırmızı sadece tehlike uyarısı). Saf siyah ve saf beyaz yok.
Mor ve ekşi yeşil düşmanların rengi; çevrede sadece "dikenli/tehlikeli bölge"
parçalarında az kullan.

---

## 4. Parça listesi

Boy, Godot'da kaç metreye ölçekleyeceğimi gösterir (Tripo her modeli ~1 birime
sığdırıyor, ölçeği ben veriyorum). Hedef tris, Akıllı Ağ'daki poligon sayısı.

### Parti 1: Haritanın iskeleti (önce bunlar)

| # | Dosya | Ne | Boy | Hedef tris | Prompt (sonuna stil bloğu) |
|---|---|---|---|---|---|
| 1 | `env_tree_oak_a` | Ana ağaç | 4 m | 1.500 | A short sturdy oak tree with a thick curved warm brown trunk, visible chunky roots, and one big round puffy canopy in muted leaf green made of three soft cloud-like lumps. |
| 2 | `env_tree_pine_a` | Çam | 4,5 m | 1.200 | A chubby pine tree with a short thick trunk and three stacked rounded cone layers of muted dark green foliage, slightly tilted top. |
| 3 | `env_tree_thorn_a` | Dikenli ölü ağaç (bölgenin teması) | 3,5 m | 1.200 | A twisted leafless old tree with a gnarled dark brown trunk and a few thick curling branches wrapped in large blunt thorny vines in dull blackberry purple. |
| 4 | `env_bush_round_a` | Çalı | 1 m | 500 | A round puffy bush made of three soft lumps of muted green leaves, with a few tiny cream flowers. |
| 5 | `env_rock_big_a` | Büyük kaya grubu (engel) | 2 m | 1.000 | A cluster of two large rounded grey boulders leaning on each other, soft green moss patches on top. |
| 6 | `env_rock_small_a` | Küçük taşlar (süs) | 0,5 m | 500 | A small group of three smooth rounded grey stones of different sizes, one with a tiny moss patch. |
| 7 | `env_stump_a` | Kütük | 0,7 m | 600 | A wide old tree stump with visible ring top, chunky roots spreading on the ground, and two small round cream-capped mushrooms on its side. |
| 8 | `env_log_fallen_a` | Devrik kütük | 0,8 m (3 m uzun) | 800 | A fallen hollow tree log lying on its side, warm brown bark, open round end showing a dark hollow, a little moss on top. |
| 9 | `env_fence_broken_a` | Kırık çit | 1 m | 600 | A short broken section of crooked wooden fence, two thick posts and two uneven planks, one plank hanging diagonally. |
| 10 | `env_grass_tuft_a` | Çim öbeği | 0,4 m | 500 | A small chunky tuft of thick stylized grass blades in muted green, blades are wide and rounded, like a little crown. |
| 11 | `env_flowers_a` | Çiçek öbeği | 0,3 m | 500 | A small cluster of five chunky stylized flowers on short thick stems, soft yellow and cream petals, round green leaves at the base. |
| 12 | `env_mushroom_a` | Mantar grubu | 0,6 m | 500 | A cluster of three cute chunky mushrooms of different sizes with round caps in soft warm orange with cream dots, thick cream stems. |

### Parti 2: Hikâye ve odak noktaları

| # | Dosya | Ne | Boy | Hedef tris | Prompt (sonuna stil bloğu) |
|---|---|---|---|---|---|
| 13 | `env_bridge_wood_a` | Küçük tahta köprü | 1 m (4 m uzun) | 1.500 | A small arched wooden footbridge with thick uneven planks, two chunky rope-tied posts at each end and simple wooden side rails. |
| 14 | `env_ruin_arch_a` | Yıkık taş kemer | 4 m | 2.500 | A crumbling old stone archway made of large rounded pale grey blocks, one side broken lower than the other, moss and a small vine growing on top. |
| 15 | `env_ruin_pillar_a` | Kırık sütun | 2,5 m | 1.000 | A broken old stone pillar with a cracked slanted top, large rounded pale grey blocks, moss at the base. |
| 16 | `env_ruin_wall_a` | Yıkık alçak duvar | 1,2 m (3 m uzun) | 1.200 | A low crumbling stone wall segment made of large rounded pale grey blocks, uneven broken top edge, a few loose blocks at its foot, moss patches. |
| 17 | `prop_campfire_a` | Kamp ateşi (ateşi Godot'da efekt olarak eklerim) | 0,6 m | 800 | A campfire pit with a ring of rounded grey stones and a few crossed chunky logs in the middle, charred dark ends, no flames. |
| 18 | `prop_tent_a` | Kaşif çadırı | 1,8 m | 1.200 | A small cozy explorer tent made of cream canvas with deep navy blue trim, propped open front flap, two wooden stakes and a rope. |
| 19 | `prop_signpost_a` | Yön tabelası (yazısız) | 1,6 m | 500 | A crooked wooden signpost with three chunky blank arrow-shaped boards pointing in different directions, no text. |
| 20 | `prop_crate_stack_a` | Sandık yığını | 1,2 m | 600 | A stack of three chunky wooden supply crates with thick dark planks, the top one slightly rotated. |
| 21 | `prop_barrel` | Fıçı (şartnamede vardı, eksikti) | 0,9 m | 500 | A chubby wooden barrel with two thick dark metal hoops, slightly leaning. |
| 22 | `env_bramble_patch_a` | Diken öbeği (düşman bölgesi işareti) | 0,8 m | 700 | A low tangled patch of thick curling bramble vines in dull blackberry purple with large blunt thorns and a few sour green leaves. |
| 23 | `env_crow_totem_a` | Karga totemi (krallık işareti) | 2,5 m | 1.000 | A carved wooden totem pole topped with a stylized round crow head with a short golden beak, deep navy blue painted feathers carved on the pole, cream stripes. |
| 24 | `env_lantern_post_a` | Fener direği (ışığı Godot'da eklerim) | 2 m | 600 | A crooked wooden post with a small hanging round lantern with a warm honey gold frame and a cream glowing panel, no flame. |

### Parti 3: Harita kenarı ve uzak görünüm

| # | Dosya | Ne | Boy | Hedef tris | Prompt (sonuna stil bloğu) |
|---|---|---|---|---|---|
| 25 | `env_tree_far_a` | Uzak ağaç (kenarlar için ucuz) | 5 m | 600 | A simple tall stylized tree with a short trunk and one big smooth oval canopy in muted dark green, very simple shape. |
| 26 | `env_cliff_a` | Kayalık duvar parçası (harita sınırı) | 3 m (6 m geniş) | 2.500 | A wide segment of chunky layered rock cliff wall in muted grey and brown with rounded edges, grass and moss along the top edge, flat back side. |

---

## 5. Üretim sırası ve kontrol

1. Önce **sadece `env_tree_oak_a`** üret ve bana gönder. Ayar ve stil
   doğruysa (boyut, renk, tris, aydınlatma) kalanına geçersin. Hata 1 modelde
   ucuz, 26 modelde pahalı.
2. Sonra Parti 1'in kalanı. Bu 12 parça ile ilk haritayı kurabilirim.
3. Parti 2 ve 3, haritaya çeşit ve hikâye katar; ikinci harita da bunlardan çıkar.

Seçerken bak: silüet net mi, alt kısım düz mü (yere otursun), havada parça
var mı, doku gölgesiz mi.

## Godot tarafı (benim yapacaklarım)

- Doku 512 px'e küçültülür, materyal matlaştırılır (`tools/glb_pack.py`).
- Engel olan parçalar (ağaç, büyük kaya, kütük, sütun) `ArenaMap` çarpışma
  listesine girer; süs parçaları (çim, çiçek, küçük taş) içinden geçilebilir.
- Tekrarlanan süsler MultiMesh ile çizilir.
- Kamp ateşi alevi, fener ışığı, sis ve ışık Godot'da eklenir.
- Harita değişiklikleri oynanış kodundan ayrı bir PR'da gelir.

---

## Kaynaklar

- Tripo, H Series (HD Model): https://www.tripo3d.ai/product-doc/ai-3d-models/h-series-hd-model
- Tripo, P Series (Smart Mesh): https://www.tripo3d.ai/product-doc/ai-3d-models/p-series-smart-mesh
- Tripo, Texture & PBR: https://www.tripo3d.ai/product-doc/module-post-processing/texture-pbr
- Tripo, How to Generate a 3D Model with H3.5: https://www.tripo3d.ai/help/getting-started/how-to-generate-a-3d-model-with-h3-5
- Tripo, Standard vs Ultra mesh: https://www.tripo3d.ai/blog/standard-vs-ultra-mesh

---

## Durum (2026-12-03)

Parti 1'in 12 parçası Tripo MCP ile üretildi ve haritaya eklendi
(`game/assets/environment/`, ham dosyalar `crowzi_assets\harita\`).
Ayarlar: Smart Mesh Nexus-v2.0-20260801, triangle, listedeki tris, doku 2K,
aydınlatma kaldırıldı, PBR kapalı.

**Kredi:** dokulu Smart Mesh üretimi parça başına yaklaşık 110 kredi tuttu
(12 parça ~1.320 kredi). Parti 2 ve 3 (14 parça) bu yüzden üretilmedi;
yapılacaksa önce maliyet planlanmalı.

MCP'nin verdiği GLB meshopt sıkıştırmalı, ortalanmış ve en uzun kenarı 1
birimdir. Oyuna girmeden önce: gltf-transform ile çözülür, pivot tabana alınır,
boy (Y) 1 birime getirilir, sonra `tools/glb_pack.py` ile 512 px'e küçültülür.
