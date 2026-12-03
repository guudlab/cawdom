# Faz 5: İçerik ve cila, ilerleme

Kaan 3 Aralık 2026'da fazlara sırayla devam edilmesini istedi. Faz 4C (sıralı arena) sunucu
barındırma gerektirdiği için atlandı; Faz 5'in barındırma gerektirmeyen dilimleri yapılıyor.
Yöntem: Claude-Code-Game-Studios reposunun "polish" aşama listesi (performans, his, oyun testi)
ve içerik denetimi rehber olarak kullanıldı; çerçeve bu repoya kurulmadı.

## Dilim 1: boss anları ve ödül gösterisi

- `ui/hud/boss_callout.gd`: boss dalgası başlarken ekranı kesen koyu bant, sağdan kayan Diken
  Kral portresi ve adı; boss yenilince altın bant ve "DİKEN KRAL YENİLDİ!". Efektleri azalt açıksa
  kayma yok, yalnızca belirip kaybolur.
- Boss ölünce büyük patlama, parçalar, toz, güçlü kamera sarsıntısı ve titreşim (`FxDirector`).
- Zaferde sonuç ekranı 2,4 sn sonra açılır (bant görünsün diye). Kazanılan yıldızlar birer birer,
  ödül kutuları sırayla "pıt" diye açılır.
- Diken Kral artık iki aşamalı: canı yarıya inince öfkelenir (`EnemyStats.enraged`): %25 hızlı
  yürür, hazırlığı %25, toparlanması %40 kısalır, %20 sert vurur; kızıl ışık, kor patlaması,
  uyarı sesi; can barında "ÖFKELİ". Sayılar PLACEHOLDER (`Balance.BOSS_ENRAGE_*`).

## Dilim 2: elit düşmanlar

- Dalga tanımının 4. sayısı elit sayısıdır (`Balance.HUNT_WAVES`): 3. ve 4. dalgada birer elit.
  Elit önce kovalayanlardan seçilir.
- Elit (`EnemyStats.elite`): 2,5 kat can, %25 büyük, %10 hızlı, %40 sert vuruş; hazırlık süresi
  aynı kalır, uyarı alanı okunabilir olsun diye. Altın ışıkla parlar. `elite` ve ölçeklenmiş can
  istemcilere eşitlenir. Sayılar PLACEHOLDER.
