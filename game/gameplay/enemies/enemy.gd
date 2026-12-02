class_name Enemy
extends Node3D
## Tüm düşmanların ortak tabanı. Can ve etkinlik sunucuya aittir ve
## StateSynchronizer ile istemcilere eşitlenir; istemcide hasar kodu çalışmaz.

signal damaged(amount: int, health_left: int)

## Eşitlenen durum.
var health: int = 0
## Etkin olmayan düşman sahnede durur ama görünmez ve hedef alınamaz.
## Düşmanlar çalışma anında oluşturulmaz; hazır havuzdan etkinleştirilir.
var active: bool = false

## Sunucuda toplam alınan hasar (doğrulama testleri için).
var total_damage_taken: int = 0


func _ready() -> void:
	add_to_group(&"enemies")


func max_health() -> int:
	return 1


func radius() -> float:
	return 0.5


func is_targetable() -> bool:
	return active and health > 0


## Yalnızca sunucu çağırır.
func take_damage(amount: int) -> void:
	if not multiplayer.is_server() or not is_targetable() or amount <= 0:
		return
	health = maxi(0, health - amount)
	total_damage_taken += amount
	damaged.emit(amount, health)
	_on_damaged()


func _on_damaged() -> void:
	pass
