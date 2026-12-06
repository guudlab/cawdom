class_name UiArt
extends RefCounted
## Pencerelerdeki 3B görünümlü resimler (kule katı, yol, madalyon, bulut, sancak).
## CC0 KayKit modellerinden tools/render_ui_art.gd ile üretilir; burada yalnızca
## hazır PNG'ler yüklenir (bkz. assets/LICENSES-CC0.md).

const DIR: String = "res://assets/ui/art/"


static func texture(art_name: String) -> Texture2D:
	return load(DIR + art_name + ".png") as Texture2D


## Verilen kutuya oranını koruyarak sığan, dokunuşu geçiren resim.
static func sprite(art_name: String, box: Vector2) -> TextureRect:
	return picture(texture(art_name), box)


static func picture(image: Texture2D, box: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = image
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = box
	rect.size = box
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect
