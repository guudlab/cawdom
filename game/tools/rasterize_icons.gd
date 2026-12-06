extends SceneTree
## Geliştirme aracı: assets/ui/icons altındaki SVG simgeleri büyük PNG olarak
## verilen klasöre yazar. tools/make_button_art.py bunları kabartmalı 3B
## simgelere çevirir; tek başına çalıştırmaya gerek yoktur.
##
## Kullanım:  godot --path game --headless -s tools/rasterize_icons.gd -- <klasör> <ad> [ad ...]

const SIDE: float = 512.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("kullanım: -- <klasör> <ad> [ad ...]")
		quit(1)
		return
	var out := args[0]
	DirAccess.make_dir_recursive_absolute(out)
	for i in range(1, args.size()):
		var text := FileAccess.get_file_as_string("res://assets/ui/icons/%s.svg" % args[i])
		var image := Image.new()
		# Simgeler 96 piksel tanımlıdır; SIDE'a büyütülür.
		if text == "" or image.load_svg_from_string(text, SIDE / 96.0) != OK:
			push_error("simge okunamadı: %s" % args[i])
			continue
		image.save_png("%s/%s.png" % [out, args[i]])
	quit()
