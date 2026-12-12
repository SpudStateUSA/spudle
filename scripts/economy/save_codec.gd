extends RefCounted
class_name SaveCodec

## Portable base64 save blobs for copy/paste (not the on-disk JSON format).

const EXPORT_MAGIC := "SPUDSAVE"
const EXPORT_FORMAT_VERSION := 1

const ERR_BAD_PREFIX := "Unrecognized save string."
const ERR_BAD_SHAPE := "Save string is malformed."
const ERR_CHECKSUM := "Checksum failed. The string may be truncated or edited."
const ERR_VERSION := "Save data version is not supported."
const ERR_EMPTY := "Save string is empty."
const ERR_TOO_LARGE := "Save string is too large."
const MAX_IMPORT_CHARS := 1024 * 1024


static func export_dict(data: Dictionary) -> String:
	var payload := JSON.stringify(data)
	var digest := _checksum(payload)
	return "%s%d:%s:%s" % [EXPORT_MAGIC, EXPORT_FORMAT_VERSION, digest, Marshalls.utf8_to_base64(payload)]


static func export_string(state: FarmState) -> String:
	var payload := JSON.stringify(Farm.to_dict(state))
	var digest := _checksum(payload)
	return "%s%d:%s:%s" % [EXPORT_MAGIC, EXPORT_FORMAT_VERSION, digest, Marshalls.utf8_to_base64(payload)]


static func import_string(catalog: Catalog, text: String) -> Dictionary:
	var trimmed := text.strip_edges()
	if trimmed == "":
		return {"ok": false, "error": ERR_EMPTY, "state": null}
	if trimmed.length() > MAX_IMPORT_CHARS:
		return {"ok": false, "error": ERR_TOO_LARGE, "state": null}
	var head_end := trimmed.find(":")
	if head_end < 0:
		return {"ok": false, "error": ERR_BAD_SHAPE, "state": null}
	var head := trimmed.substr(0, head_end)
	if head != "%s%d" % [EXPORT_MAGIC, EXPORT_FORMAT_VERSION]:
		return {"ok": false, "error": ERR_BAD_PREFIX, "state": null}
	var tail := trimmed.substr(head_end + 1)
	var digest_end := tail.find(":")
	if digest_end < 0:
		return {"ok": false, "error": ERR_BAD_SHAPE, "state": null}
	var digest := tail.substr(0, digest_end)
	var b64 := tail.substr(digest_end + 1)
	if b64 == "":
		return {"ok": false, "error": ERR_BAD_SHAPE, "state": null}
	var json_text := Marshalls.base64_to_utf8(b64)
	if json_text == "":
		return {"ok": false, "error": ERR_BAD_SHAPE, "state": null}
	if _checksum(json_text) != digest:
		return {"ok": false, "error": ERR_CHECKSUM, "state": null}
	var parsed = JSON.parse_string(json_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "error": ERR_BAD_SHAPE, "state": null}
	var imported := Farm.from_dict(catalog, parsed)
	if imported == null:
		return {"ok": false, "error": ERR_VERSION, "state": null}
	return {"ok": true, "error": "", "state": imported}


static func _checksum(text: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(text.to_utf8_buffer())
	return ctx.finish().hex_encode().substr(0, 16)