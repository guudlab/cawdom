class_name ShaderBank
extends RefCounted
## Koddan kurulan gölgelendiricilerin (Shader.new + code) ortak deposu.
##
## Neden: gl_compatibility çizicisi her Shader nesnesini ayrı derler. Bir ekran
## her açılışta `Shader.new()` ile aynı kodu yeniden kurarsa telefon her
## açılışta derlemeyi baştan yapar ve ekran bir an donar. Buradan alınan
## gölgelendirici süreç boyunca tektir: bir kez derlenir (bkz. BootWarmup).

static var _by_code: Dictionary[String, Shader] = {}


## `code` için ortak gölgelendirici (ilk istekte kurulur).
static func of(code: String) -> Shader:
	var shader: Shader = _by_code.get(code)
	if shader == null:
		shader = Shader.new()
		shader.code = code
		_by_code[code] = shader
	return shader
