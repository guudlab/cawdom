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

# --- Faz 2: oyuncu canı ve kaçınma ---

const PLAYER_MAX_HEALTH: int = 100
const PLAYER_RADIUS: float = 0.4
## Yere düşen oyuncunun kendiliğinden kalkma süresi (tick) ve kalktığındaki canı.
## PLACEHOLDER: Takım arkadaşının kaldırması (revive) eklenince değişecek.
const PLAYER_REVIVE_TICKS: int = 150
const PLAYER_REVIVE_HEALTH: int = 50

## Kaçınma (dodge): kısa, hızlı bir atılma. İlk tick'lerinde hasar alınmaz.
const DODGE_SPEED: float = 14.0
const DODGE_TICKS: int = 8
const DODGE_IFRAME_TICKS: int = 7
const DODGE_COOLDOWN_TICKS: int = 30

# --- Faz 2: kovalayan düşman (ilk arketip) ---

const CHASER_MAX_HEALTH: int = 80
const CHASER_RADIUS: float = 0.5
const CHASER_SPEED: float = 3.6
## Bu mesafeye girince saldırıya hazırlanır (windup).
const CHASER_ATTACK_RANGE: float = 1.7
## Vuruşun menzili ve yarım açısı; hazırlık başladığındaki yöne göre sabittir.
const CHASER_STRIKE_RANGE: float = 2.1
const CHASER_STRIKE_HALF_ANGLE_DEG: float = 50.0
const CHASER_WINDUP_TICKS: int = 18
const CHASER_RECOVER_TICKS: int = 24
const CHASER_DAMAGE: int = 15

## Düşman vuruşu, vurulduğu tick'ten bu kadar sonra sonuçlandırılır. Böylece
## gecikmeli gelen kaçınma girdisi (ping) sunucuya ulaşmış olur ve zamanında
## kaçınan oyuncu haksız yere hasar almaz.
const STRIKE_GRACE_TICKS: int = 5

# --- Faz 2: av döngüsü ---

## Her dalgadaki düşman sayısı.
## PLACEHOLDER: Av tanımları veri dosyalarına taşınacak.
const HUNT_WAVES: Array[int] = [2, 3, 4]
const HUNT_WAVE_DELAY_TICKS: int = 60
const HUNT_RESTART_DELAY_TICKS: int = 240
