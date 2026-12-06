class_name BuildInfo
extends RefCounted
## Oyunun sürümü ve hangi derlemeden geldiği. Lobinin köşesinde görünür; hata
## bildirirken "hangi sürümdü?" sorusunun cevabıdır (Faz 6, yayın hazırlığı).
##
## VERSION elle artırılır (anlamlı sürüm: büyük.küçük.yama). Derleme bilgisi
## iOS derlemesinde CI tarafından `res://build_info.txt` dosyasına yazılır
## (commit kısa kimliği ve tarih); dosya yoksa "geliştirme" yazar.

const VERSION: String = "0.5.0"
const BUILD_FILE: String = "res://build_info.txt"


## Derleme satırı, ör. "a1b2c3d · 2026-12-03". Dosya yoksa "geliştirme".
static func build() -> String:
	if not FileAccess.file_exists(BUILD_FILE):
		return "geliştirme"
	var text := FileAccess.get_file_as_string(BUILD_FILE).strip_edges()
	return text if text != "" else "geliştirme"


## Ekranda gösterilen tam sürüm, ör. "v0.5.0 · a1b2c3d · 2026-12-03".
static func label() -> String:
	return "v%s · %s" % [VERSION, build()]


## Geliştirme derlemesi mi (CI'nin yazdığı derleme dosyası yok)? Sürüm yazısı
## lobide yalnızca o zaman görünür.
static func is_dev() -> bool:
	return not FileAccess.file_exists(BUILD_FILE)
