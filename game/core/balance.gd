class_name Balance
extends RefCounted
## Denge sabitleri (Faz 0 prototipi).
##
## PLACEHOLDER: Faz 2'de bu değerler `data/` altındaki Resource dosyalarına
## taşınacak. Şimdilik tek yerde durmaları, istemci ve sunucunun aynı sayıları
## kullanmasını garanti eder.

## Sunucunun saniyedeki simülasyon adımı. project.godot içindeki
## netfox/time/tickrate ile aynı olmalıdır (testte doğrulanır).
const TICKRATE: int = 30

## Oyuncu yürüme hızı (metre/saniye).
const PLAYER_SPEED: float = 6.0

## Kare arenanın merkezden kenara uzaklığı (metre).
const ARENA_HALF_EXTENT: float = 12.0

## Yakın saldırı menzili (metre) ve yarım açısı (derece).
const MELEE_RANGE: float = 2.2
const MELEE_HALF_ANGLE_DEG: float = 60.0

## Yakın saldırının taban hasarı ve iki saldırı arası bekleme (tick).
const MELEE_BASE_DAMAGE: int = 20
const ATTACK_COOLDOWN_TICKS: int = 12

## Eğitim kuklası.
const DUMMY_MAX_HEALTH: int = 500
const DUMMY_RADIUS: float = 0.6
const DUMMY_RESPAWN_TICKS: int = 90
