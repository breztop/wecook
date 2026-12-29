extends RefCounted
## Versioned deterministic seed for new development runs. Separate streams avoid
## global RNG state and changes to decor accidentally changing tomorrow's shop.
const LIMIT := 100000000
const CODE_PREFIX := "W2" # Catalogue/operating-policy revision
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


# Share the complete starting configuration, not just the random number.
# The selected venue, cuisine, theme and run type also affect the result.
static func run_code(seed: int, family: int, layout: int, theme: int, players: int, variant_index: int) -> String:
	return "%s-%08d-%02d-%d-%d-%d-%d" % [CODE_PREFIX,normalize(seed),family,layout,theme,players,variant_index]


static func parse_code(value: String, families: int, layouts: int, themes: int) -> Dictionary:
	var text := value.strip_edges().to_upper()
	var parts := text.split("-")
	if parts.size() != 7 or parts[0] != CODE_PREFIX:
		return {}
	for part in parts.slice(1):
		if part.is_empty() or not part.is_valid_int():
			return {}
	var seed := int(parts[1])
	var family := int(parts[2])
	var layout := int(parts[3])
	var theme := int(parts[4])
	var players := int(parts[5])
	var variant_index := int(parts[6])
	if seed < 0 or seed >= LIMIT or family < 0 or family >= families or layout < 0 or layout >= layouts or theme < 0 or theme >= themes or players not in [1,2,3,4] or variant_index not in [0,1,2,3]:
		return {}
	if text != run_code(seed,family,layout,theme,players,variant_index):
		return {}
	return {"seed":seed,"family":family,"layout":layout,"theme":theme,"players":players,"variant_index":variant_index}
