class_name ServerBackend
extends RefCounted
## Oyun sunucusunun Nakama'ya sunucu anahtarıyla (http_key) yaptığı çağrılar.
## İstemci bu yolu kullanamaz; anahtar yalnızca sunucuda bulunur.

const MAX_ATTEMPTS: int = 3
const RETRY_DELAY_SECONDS: float = 1.5
const REQUEST_TIMEOUT_SECONDS: float = 6.0


## Kalıcı kayıt için üç koşul gerekir: bilet doğrulaması açık (oyuncu kimliği
## backend'den geliyor), CROWZI_BACKEND_URL ve CROWZI_BACKEND_HTTP_KEY tanımlı.
static func enabled(admission: PlayerAdmission) -> bool:
	return admission.requires_ticket() and LaunchOptions.server_backend_url != "" \
			and LaunchOptions.server_backend_key != ""


## `rpc_name` RPC'sini çağırır. Başarıda yanıt gövdesi (boşsa {"ok": true}),
## başarısızlıkta boş sözlük döner. Ağ hatası birkaç kez yinelenir; 4xx yinelenmez.
## `owner` isteğin bağlanacağı düğümdür (HTTPRequest ağaçta olmalı).
static func call_rpc(owner: Node, rpc_name: String, body: Dictionary) -> Dictionary:
	var url := "%s/v2/rpc/%s?http_key=%s&unwrap" % [
		LaunchOptions.server_backend_url, rpc_name, LaunchOptions.server_backend_key.uri_encode()]
	var text := JSON.stringify(body)
	for attempt in MAX_ATTEMPTS:
		var http := HTTPRequest.new()
		http.timeout = REQUEST_TIMEOUT_SECONDS
		owner.add_child(http)
		var err := http.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, text)
		if err == OK:
			var response: Array = await http.request_completed
			http.queue_free()
			if response[0] == HTTPRequest.RESULT_SUCCESS and response[1] == 200:
				var parsed: Variant = JSON.parse_string((response[3] as PackedByteArray).get_string_from_utf8())
				if parsed is Dictionary and not (parsed as Dictionary).is_empty():
					return parsed
				return {"ok": true}
			push_warning("[backend] %s başarısız (deneme %d, sonuç %d, HTTP %d)" % [
				rpc_name, attempt + 1, response[0], response[1]])
			# İstek geçersizse (4xx) yinelemek sonucu değiştirmez.
			if response[1] >= 400 and response[1] < 500:
				return {}
		else:
			http.queue_free()
			push_warning("[backend] %s başlatılamadı (hata %d)" % [rpc_name, err])
		await owner.get_tree().create_timer(RETRY_DELAY_SECONDS).timeout
	return {}
