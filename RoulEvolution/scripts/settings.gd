class_name Settings
extends RefCounted

# Phones get a lighter version: fewer particles, no edge smoothing and a lower
# frame rate. It looks the same, just a little less busy, and saves battery.
static var lite := false


static func detect() -> void:
	lite = OS.has_feature("web_android") or OS.has_feature("web_ios") \
		or OS.has_feature("android") or OS.has_feature("ios")


# How many of something to draw: the full amount on computers, fewer on phones.
static func amount(full: int) -> int:
	return maxi(int(full * 0.5), 1) if lite else full
