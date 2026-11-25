extends RefCounted
class_name LogMoney

## Decimal significand in [1, 10) plus a base-10 exponent.
## Adds drop a term more than 18 digits smaller, which is the point of the form.
var sig: float = 0.0
var exp: int = 0


static func zero() -> LogMoney:
	return LogMoney.new()


static func from_number(n: float) -> LogMoney:
	var money := LogMoney.new()
	if is_nan(n) or is_inf(n) or n == 0.0:
		return money
	var sign := 1.0
	var mag := n
	if mag < 0.0:
		sign = -1.0
		mag = -mag
	var exponent := int(floor(log(mag) / log(10.0)))
	var significand := mag / pow(10.0, float(exponent))
	money.sig = sign * significand
	money.exp = exponent
	money._normalize()
	return money


static func from_parts(significand: float, exponent: int) -> LogMoney:
	var money := LogMoney.new()
	money.sig = significand
	money.exp = exponent
	money._normalize()
	return money


static func parse(value) -> LogMoney:
	if value is LogMoney:
		return (value as LogMoney).dup()
	if value == null:
		return zero()
	var kind := typeof(value)
	if kind == TYPE_INT or kind == TYPE_FLOAT:
		return from_number(float(value))
	if kind == TYPE_STRING:
		return _from_text(str(value))
	if kind == TYPE_DICTIONARY:
		var row: Dictionary = value
		if row.has("sig") or row.has("exp"):
			return from_parts(float(row.get("sig", 0.0)), int(row.get("exp", 0)))
	return zero()


static func larger(a, b) -> LogMoney:
	var left := parse(a)
	if left.cmp(b) >= 0:
		return left
	return parse(b)


func dup() -> LogMoney:
	var copy := LogMoney.new()
	copy.sig = sig
	copy.exp = exp
	return copy


func to_dict() -> Dictionary:
	return {"sig": sig, "exp": exp}


func to_float() -> float:
	if sig == 0.0 or is_nan(sig):
		return 0.0
	if exp > 308:
		return INF if sig > 0.0 else -INF
	if exp < -300:
		return 0.0
	return sig * pow(10.0, float(exp))


func log10_value() -> float:
	if sig == 0.0:
		return -INF
	if sig < 0.0:
		return NAN
	return log(sig) / log(10.0) + float(exp)


func add(other) -> LogMoney:
	var right := LogMoney.parse(other)
	if sig == 0.0:
		return right
	if right.sig == 0.0:
		return dup()
	var hi := self
	var lo := right
	if right.exp > exp or (right.exp == exp and absf(right.sig) > absf(sig)):
		hi = right
		lo = self
	var delta := hi.exp - lo.exp
	if delta > 18:
		return hi.dup()
	var scaled := lo.sig * pow(10.0, -float(delta))
	return LogMoney.from_parts(hi.sig + scaled, hi.exp)


func sub(other) -> LogMoney:
	var right := LogMoney.parse(other)
	return add(LogMoney.from_parts(-right.sig, right.exp))


func mul(other) -> LogMoney:
	var right := LogMoney.parse(other)
	if sig == 0.0 or right.sig == 0.0:
		return LogMoney.zero()
	return LogMoney.from_parts(sig * right.sig, exp + right.exp)


func max_zero() -> LogMoney:
	if sig < 0.0:
		return LogMoney.zero()
	return dup()


func cmp(other) -> int:
	var right := LogMoney.parse(other)
	if sig == 0.0 and right.sig == 0.0:
		return 0
	if sig == 0.0:
		return -1 if right.sig > 0.0 else 1
	if right.sig == 0.0:
		return 1 if sig > 0.0 else -1
	var sign := 1 if sig > 0.0 else -1
	var other_sign := 1 if right.sig > 0.0 else -1
	if sign != other_sign:
		return sign
	if exp != right.exp:
		var by_exp := 1 if exp > right.exp else -1
		return by_exp * sign
	var diff := sig - right.sig
	if absf(diff) <= 1e-9 * maxf(absf(sig), 1.0):
		return 0
	var by_sig := 1 if diff > 0.0 else -1
	return by_sig * sign


func gt(other) -> bool:
	return cmp(other) > 0


func ge(other) -> bool:
	return cmp(other) >= 0


func lt(other) -> bool:
	return cmp(other) < 0


func le(other) -> bool:
	return cmp(other) <= 0


func eq_approx(other) -> bool:
	var right := LogMoney.parse(other)
	if cmp(right) == 0:
		return true
	if sig == 0.0 or right.sig == 0.0:
		return absf(to_float() - right.to_float()) <= 0.000001
	return absf(log10_value() - right.log10_value()) <= 0.000001


func ratio_clamped(other) -> float:
	var right := LogMoney.parse(other)
	if right.sig <= 0.0:
		return 1.0
	if sig <= 0.0:
		return 0.0
	var diff := log10_value() - right.log10_value()
	if diff >= 0.0:
		return 1.0
	if diff <= -6.0:
		return 0.0
	return pow(10.0, diff)


func _normalize() -> void:
	if is_nan(sig) or is_inf(sig) or sig == 0.0:
		sig = 0.0
		exp = 0
		return
	var sign := 1.0 if sig > 0.0 else -1.0
	var mag := absf(sig)
	if mag == 0.0 or is_nan(mag) or is_inf(mag):
		sig = 0.0
		exp = 0
		return
	var shift := int(floor(log(mag) / log(10.0)))
	if shift != 0:
		mag /= pow(10.0, float(shift))
		exp += shift
	if mag >= 10.0:
		mag /= 10.0
		exp += 1
	elif mag < 1.0:
		mag *= 10.0
		exp -= 1
	if mag < 1e-12:
		sig = 0.0
		exp = 0
		return
	sig = sign * mag


func _to_string() -> String:
	if sig == 0.0:
		return "0"
	return str(snapped(sig, 0.0000001)) + "e" + str(exp)


static func _from_text(text: String) -> LogMoney:
	var raw := text.strip_edges()
	if raw == "" or raw == "0":
		return zero()
	var marker := "e"
	if raw.contains("E"):
		marker = "E"
	if raw.contains(marker):
		var bits := raw.split(marker)
		if bits.size() >= 2:
			return from_parts(float(bits[0]), int(bits[1]))
	return from_number(float(raw))
