extends Node
## Versão instalada no celular (app/PWA):
## - pede ao navegador para NÃO apagar os dados do jogo (recorde, configurações);
##   eles ficam só no aparelho, nunca vão para o GitHub;
## - compara a versão do jogo com a publicada no GitHub Pages e, se houver
##   uma nova, oferece atualizar (limpa o cache do app e recarrega).

var main: Node
var local_version := ""
var http: HTTPRequest


func start() -> void:
	if not OS.has_feature("web"):
		return
	local_version = _read_local()
	JavaScriptBridge.eval("if (navigator.storage && navigator.storage.persist) navigator.storage.persist();", true)
	var href = JavaScriptBridge.eval("window.location.href.split('?')[0].split('#')[0]", true)
	if typeof(href) != TYPE_STRING or not String(href).begins_with("http"):
		return
	var base := String(href)
	base = base.substr(0, base.rfind("/") + 1)
	http = HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(_on_done)
	http.request(base + "versao.txt?t=%d" % Time.get_unix_time_from_system())


func _read_local() -> String:
	var f := FileAccess.open("res://versao.txt", FileAccess.READ)
	if f == null:
		return ""
	return f.get_as_text().strip_edges()


func _on_done(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return   # sem internet: joga a versão que já está no aparelho
	var remote := body.get_string_from_utf8().strip_edges()
	if remote == "" or local_version == "" or remote == local_version:
		return
	_offer.call_deferred(remote)


func _offer(remote: String) -> void:
	if main.state != "title":
		return
	main.open_menu("NOVA VERSÃO DISPONÍVEL",
		"Saiu uma atualização do jogo (versão %s; você tem a %s).\n\nSeu recorde e suas configurações ficam guardados no aparelho e não se perdem." % [remote, local_version],
		[["Atualizar agora", apply_update], ["Voltar (jogar esta versão)", _later]])


func _later() -> void:
	main.menu_layer.visible = false
	main.current_options = []
	main.state = "title"


## Apaga só o cache dos arquivos do jogo (não os dados salvos) e recarrega.
func apply_update() -> void:
	JavaScriptBridge.eval("""
		(async () => {
			try {
				if ('serviceWorker' in navigator) {
					for (const r of await navigator.serviceWorker.getRegistrations()) await r.unregister();
				}
				if (window.caches) {
					for (const k of await caches.keys()) await caches.delete(k);
				}
			} catch (e) {}
			window.location.reload();
		})();
	""", true)
