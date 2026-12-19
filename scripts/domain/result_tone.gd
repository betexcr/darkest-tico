extends RefCounted
class_name ResultTone

## Good (1), bad (-1) or neutral (0) news for a result line of an event, trap or hazard
## (P7-05b). The code that writes the line says what it means, so the expedition's result card
## (green ▲ / red ▼) never reads the words, which change with the language:
##   logs.append(ResultTone.bad(tr("%s pierde %d PV.") % [name, n]))
##   ResultTone.of(line)      # 1, -1 or 0 (a line nobody tagged)
## Stress reads the other way round: ResultTone.by_sign(line, delta, false).

## The newest tagged lines; the older half is forgotten when it fills up (a card shows the
## lines just made).
static var _tones: Dictionary = {}
const KEEP := 256  # structural: lines remembered


static func tag(line: String, tone: int) -> String:
	if _tones.size() >= KEEP and not _tones.has(line):
		for k in _tones.keys().slice(0, KEEP / 2):  # structural: drop the older half
			_tones.erase(k)
	_tones.erase(line)  # a line made again counts as new
	_tones[line] = signi(tone)
	return line


static func good(line: String) -> String:
	return tag(line, 1)


static func bad(line: String) -> String:
	return tag(line, -1)


## Good when `delta` goes the right way: up for PV, Luz and colones, down for stress.
static func by_sign(line: String, delta: int, up_is_good: bool = true) -> String:
	if delta == 0:
		return line
	return tag(line, 1 if (delta > 0) == up_is_good else -1)


static func has(line: String) -> bool:
	return _tones.has(line)


static func of(line: String) -> int:
	return int(_tones.get(line, 0))
