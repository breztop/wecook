extends RefCounted
## Versioned deterministic seed for new development runs. Separate streams avoid
## global RNG state and changes to decor accidentally changing tomorrow's shop.
const LIMIT := 100000000
const DOMAIN_LAYOUT := 101
const DOMAIN_DAY := 211

static func normalize(value: int) -> int:
	return posmod(value,LIMIT)

static func stream(value: int, domain: int, context: int, step: int = 0) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	# Bounded integer mixing (no platform floating-point hash, no global RNG).
	var mixed := normalize(value)
	for part in [domain,context,step]:
		mixed = posmod(mixed * 48271 + posmod(part,LIMIT) * 69621 + 17,2147483647)
	rng.seed = mixed
	return rng

static func digits(text: String) -> String:
	var result := ""
	for ch in text:
		if ch >= "0" and ch <= "9":
			result += ch
			if result.length() == 8: break
	return result
