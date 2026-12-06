extends Node

# Tiny async HTTPS helper. Only https URLs are allowed.
# Returns {"code": int, "text": String, "error": String} ("" error = transport OK).
func send(method: int, url: String, body: String, headers: PackedStringArray) -> Dictionary:
    if not url.begins_with("https://"):
        return {"code": 0, "text": "", "error": "https required"}
    var req := HTTPRequest.new()
    req.timeout = 20.0
    add_child(req)
    var err := req.request(url, headers, method, body)
    if err != OK:
        req.queue_free()
        return {"code": 0, "text": "", "error": "request error %d" % err}
    var res: Array = await req.request_completed
    req.queue_free()
    var transport_ok: bool = int(res[0]) == HTTPRequest.RESULT_SUCCESS
    var text: String = (res[3] as PackedByteArray).get_string_from_utf8()
    return {"code": int(res[1]), "text": text, "error": "" if transport_ok else "network %d" % int(res[0])}
