extends RefCounted
class_name BigNumber

const SUFFIXES: PackedStringArray = [
	"", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc",
]


static func format(value: float, mode: String = "short") -> String:
	if mode == "scientific":
		return _sci(value, false)
	if mode == "engineering":
		return _sci(value, true)
	return _short(value)


## Integer mantissa for shop price buttons and spend-confirm cost copy only.
static func format_shop(value: float, mode: String = "short") -> String:
	var sign := ""
	var n := value
	if n < 0.0:
		sign = "-"
		n = -n
	if is_nan(n) or is_inf(n):
		return sign + "0"
	if n < 1000.0:
		return sign + str(int(roundf(n)))
	if mode == "scientific":
		return _sci_shop(n, sign, false)
	if mode == "engineering":
		return _sci_shop(n, sign, true)
	return _short_shop(n, sign)


static func _short(value: float) -> String:
	var sign := ""
	var n := value
	if n < 0.0:
		sign = "-"
		n = -n
	if is_nan(n) or is_inf(n):
		return sign + "0"
	if n < 1000.0:
		var rounded: float = roundf(n)
		if abs(n - rounded) < 0.05:
			return sign + str(int(rounded))
		return sign + _fixed(n, 1)
	var idx := 0
	while n >= 1000.0 and idx < SUFFIXES.size() - 1:
		n /= 1000.0
		idx += 1
	return sign + _fixed(n, 2) + SUFFIXES[idx]


static func _fixed(n: float, decimals: int) -> String:
	var scale := 1.0
	for _i in decimals:
		scale *= 10.0
	var scaled := roundf(n * scale)
	var whole := int(scaled / scale)
	var frac := int(absf(scaled)) % int(scale)
	var frac_text := str(frac)
	while frac_text.length() < decimals:
		frac_text = "0" + frac_text
	return str(whole) + "." + frac_text


static func _sci(value: float, engineering: bool) -> String:
	var n := absf(value)
	if n < 0.0000001:
		return "0"
	var sign := ""
	if value < 0.0:
		sign = "-"
	var exp := int(floor(log(n) / log(10.0)))
	var mant := n / pow(10.0, float(exp))
	if mant >= 9.995:
		mant /= 10.0
		exp += 1
	if engineering:
		var snap := posmod(exp, 3)
		exp -= snap
		mant *= pow(10.0, float(snap))
	return sign + _fixed(mant, 2) + "e" + str(exp)


static func _short_shop(n: float, sign: String) -> String:
	var idx := 0
	while n >= 1000.0 and idx < SUFFIXES.size() - 1:
		n /= 1000.0
		idx += 1
	var mant := roundf(n)
	while mant >= 1000.0 and idx < SUFFIXES.size() - 1:
		mant /= 1000.0
		idx += 1
	return sign + str(int(mant)) + SUFFIXES[idx]


static func _sci_shop(n: float, sign: String, engineering: bool) -> String:
	if n < 0.0000001:
		return sign + "0"
	var exp := int(floor(log(n) / log(10.0)))
	var mant := n / pow(10.0, float(exp))
	if mant >= 9.995:
		mant /= 10.0
		exp += 1
	if engineering:
		var snap := posmod(exp, 3)
		exp -= snap
		mant *= pow(10.0, float(snap))
	var mant_i := int(roundf(mant))
	if engineering:
		if mant_i >= 1000:
			mant_i = 1
			exp += 3
	else:
		if mant_i >= 10:
			mant_i = 1
			exp += 1
	return sign + str(mant_i) + "e" + str(exp)
