# Av Yolu (hunt progress map)

Lobideki bölüm kartı artık **Av Yolu** haritasını açar: aşağı doğru kıvrılan bir yol, her bölümde 4 nokta.

## Veri
- `game/data/hunt_path.json`: her bölüme uygulanan şablon (`oncu` 2 dalga, `pusu` boss öncesi tüm dalgalar, `sandik` ödül sandığı, `boss` tam bölüm). `chapters` ile bölüm bazında şablon ezilebilir; `chest` sandık türünü, `enemy_names` düşman adlarını verir.
- `game/core/hunt_path.gd` (`HuntPath`): saf kurallar, UI'ya bağlı değil. Durumlar: LOCKED, CURRENT, COMPLETED, REWARD (açılmayı bekleyen sandık), CLAIMED.
- İlerleme sunucuda: `progress.path_cleared` (geçilen nokta sayısı) ve `progress.path_chests` (açılan sandık id'leri). Eski kayıtlar `chapters_cleared`'dan türetilir.

## Akış
1. Oyuncu bir noktayı seçer -> `Session.path_node` -> `HuntDirector.path_node` (senkron). Dalga sayısı `HuntPath.wave_limit`.
2. Zafer -> `RewardService` yolu ilerletir (TestSave `grant.path_node`, Nakama `grant.path_cleared`), sonuç ekranında "Sıradaki av" düğmesi bir sonraki noktayı başlatır.
3. Lobiye dönüşte harita yeni ilerlemeyi animasyonla gösterir (tamamlandı, yol dolar, yeni nokta açılır).
4. Sandık noktası `Backend.season("claim_path_chest")` ile sunucuda bir kez açılır.

## UI (`game/ui/hunt_map/`)
- `HuntMapLayout` (Curve2D yol, nokta konumları), `HuntMapRegion` (bölüm zemini, `_draw`, yalnız değişince çizer), `PathNodeButton`, `NodeInfoPanel`, `MapBurst`, `HuntMapScreen`.
- Döngülü animasyonlar sadece görünürken çalışır; `reduce_effects` açıkken kapalı.

## Test
- `tests/unit/test_hunt_path.gd`, `tests/unit/test_hunt_map.gd`
- `python3 tools/hunt_check.py --solo --path-node 1 --waves 2`
- Önizleme: `godot -s tools/hunt_map_preview.gd -- --cleared=8 --select=11 --shot=out.png`
