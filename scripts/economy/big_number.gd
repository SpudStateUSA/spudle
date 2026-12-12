extends RefCounted
class_name BigNumber

const SUFFIXES: PackedStringArray = [
	"", "K", "M", "B", "T", "q", "Q", "s", "S",
]


static func format(value, mode: String = "short") -> String:
	var money := LogMoney.parse(value)
	if money.sig == 0.0 or is_nan(money.sig):
		return "0"
	var sign := ""
	if money.sig < 0.0:
		sign = "-"
	if mode == "scientific":
		return sign + _sci_mag(money, false)
	if mode == "engineering":
		return sign + _sci_mag(money, true)
	if mode == "letters":
		return sign + _letters_mag(money)
	return sign + _short_mag(money)


## Whole-number mantissa for shop prices. Same suffixes as format().
static func format_shop(value, mode: String = "short") -> String:
	var money := LogMoney.parse(value)
	if money.sig == 0.0 or is_nan(money.sig):
		return "0"
	var sign := ""
	if money.sig < 0.0:
		sign = "-"
	if mode == "letters":
		if money.exp >= 27:
			return sign + _letters_shop_mag(money)
		return _format_shop_number(money.to_float(), "short", sign)
	if money.exp >= 27:
		if mode == "engineering":
			return sign + _sci_shop_mag(money, true)
		return sign + _sci_shop_mag(money, false)
	return _format_shop_number(money.to_float(), mode, sign)


static func _suffix_for_idx(idx: int, letters: bool) -> String:
	if idx < SUFFIXES.size():
		return SUFFIXES[idx]
	if not letters:
		return ""
	var letter_idx := idx - SUFFIXES.size()
	var first := letter_idx / 26
	var second := letter_idx % 26
	return char(ord("a") + first) + char(ord("a") + second)


static func _short_mag(money: LogMoney) -> String:
	return _scaled_mag(money, false)


static func _letters_mag(money: LogMoney) -> String:
	return _scaled_mag(money, true)


static func _scaled_mag(money: LogMoney, letters: bool) -> String:
	var exponent := money.exp
	var significand := absf(money.sig)
	if exponent < 3:
		return _under_thousand(money.to_float())
	var idx := int(exponent / 3)
	var rem := exponent % 3
	var mant := significand * pow(10.0, float(rem))
	mant = _round_sig(mant)
	if mant >= 1000.0:
		mant /= 1000.0
		idx += 1
	var suffix := _suffix_for_idx(idx, letters)
	if suffix == "" and idx >= SUFFIXES.size() and not letters:
		return _sci_mag(money, false)
	if idx < 0:
		return _under_thousand(money.to_float())
	return _sig_text(mant) + suffix


static func _letters_shop_mag(money: LogMoney) -> String:
	var exponent := money.exp
	var mant := absf(money.sig)
	var idx := int(exponent / 3)
	var rem := exponent % 3
	mant *= pow(10.0, float(rem))
	var whole := int(round(mant))
	while whole >= 1000 and _suffix_for_idx(idx + 1, true) != "":
		whole = int(round(float(whole) / 1000.0))
		idx += 1
	return str(whole) + _suffix_for_idx(idx, true)


static func _under_thousand(n: float) -> String:
	if n < 0.0:
		n = -n
	if n >= 999.5:
		return "1.00K"
	if n >= 100.0:
		return str(int(round(n)))
	if n >= 10.0:
		var tenths: float = round(n * 10.0) / 10.0
		if absf(tenths - round(tenths)) < 0.001:
			return str(int(round(tenths)))
		return _fixed(tenths, 1)
	var hundredths: float = round(n * 100.0) / 100.0
	if absf(hundredths - round(hundredths)) < 0.001:
		return str(int(round(hundredths)))
	if absf(hundredths * 10.0 - round(hundredths * 10.0)) < 0.001:
		return _fixed(hundredths, 1)
	return _fixed(hundredths, 2)


static func _round_sig(mant: float) -> float:
	if mant >= 100.0:
		return round(mant)
	if mant >= 10.0:
		return round(mant * 10.0) / 10.0
	return round(mant * 100.0) / 100.0


static func _sig_text(mant: float) -> String:
	if mant >= 100.0:
		return str(int(round(mant)))
	if mant >= 10.0:
		return _fixed(mant, 1)
	return _fixed(mant, 2)


static func _sci_mag(money: LogMoney, engineering: bool) -> String:
	var exponent := money.exp
	var mant := absf(money.sig)
	if mant >= 9.995:
		mant /= 10.0
		exponent += 1
	if engineering:
		var snap := exponent % 3
		if snap < 0:
			snap += 3
		exponent -= snap
		mant *= pow(10.0, float(snap))
	return _fixed(mant, 2) + "e" + str(exponent)


static func _sci_shop_mag(money: LogMoney, engineering: bool) -> String:
	var exponent := money.exp
	var mant := absf(money.sig)
	if mant >= 9.5:
		mant /= 10.0
		exponent += 1
	if engineering:
		var snap := exponent % 3
		if snap < 0:
			snap += 3
		exponent -= snap
		mant *= pow(10.0, float(snap))
	var whole := int(round(mant))
	if engineering and whole >= 1000:
		whole = 1
		exponent += 3
	elif not engineering and whole >= 10:
		whole = 1
		exponent += 1
	return str(whole) + "e" + str(exponent)


static func _fixed(n: float, decimals: int) -> String:
	var scale := 1.0
	for _i in decimals:
		scale *= 10.0
	var scaled: float = round(n * scale)
	var whole := int(scaled / scale)
	var frac := int(absf(scaled)) % int(scale)
	var frac_text := str(frac)
	while frac_text.length() < decimals:
		frac_text = "0" + frac_text
	return str(whole) + "." + frac_text


static func _format_shop_number(value: float, mode: String, sign: String) -> String:
	var n := value
	if n < 0.0:
		n = -n
		if sign == "":
			sign = "-"
	if is_nan(n) or is_inf(n):
		return sign + "0"
	if n < 1000.0:
		return sign + str(int(round(n)))
	if mode == "scientific":
		return _sci_shop(n, sign, false)
	if mode == "engineering":
		return _sci_shop(n, sign, true)
	return _short_shop(n, sign)


static func _short_shop(n: float, sign: String) -> String:
	var idx := 0
	while n >= 1000.0 and idx < SUFFIXES.size() - 1:
		n /= 1000.0
		idx += 1
	var mant: float = round(n)
	while mant >= 1000.0 and idx < SUFFIXES.size() - 1:
		mant /= 1000.0
		idx += 1
	if mant >= 1000.0:
		return _sci_shop(mant * pow(1000.0, float(idx)), sign, false)
	return sign + str(int(mant)) + SUFFIXES[idx]


static func _sci_shop(n: float, sign: String, engineering: bool) -> String:
	if n < 0.0000001:
		return sign + "0"
	var exponent := int(floor(log(n) / log(10.0)))
	var mant := n / pow(10.0, float(exponent))
	if mant >= 9.995:
		mant /= 10.0
		exponent += 1
	if engineering:
		var snap := posmod(exponent, 3)
		exponent -= snap
		mant *= pow(10.0, float(snap))
	var mant_i := int(round(mant))
	if engineering:
		if mant_i >= 1000:
			mant_i = 1
			exponent += 3
	else:
		if mant_i >= 10:
			mant_i = 1
			exponent += 1
	return sign + str(mant_i) + "e" + str(exponent)