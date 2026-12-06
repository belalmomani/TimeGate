extends RefCounted

# SDK-independent rules for when an ad MAY appear: only at the gate, only with consent, rarely.
const MIN_TRIPS_BETWEEN_ADS := 2
const MIN_SECONDS_BETWEEN_ADS := 240.0

static var _last_shown := -9999.0


static func allowed(at_gate: bool, now: float) -> bool:
    var d: Dictionary = SaveStore.data
    return at_gate and Svc.ads_enabled() and int(d.get("adsConsent", 0)) == 1 and int(d.get("tripsSinceAd", 0)) >= MIN_TRIPS_BETWEEN_ADS and now - _last_shown >= MIN_SECONDS_BETWEEN_ADS


static func try_show(at_gate: bool, now: float) -> void:
    if not allowed(at_gate, now):
        return
    Svc.show_interstitial(_on_shown.bind(now))


static func _on_shown(shown: bool, now: float) -> void:
    if shown:
        _last_shown = now
        SaveStore.data["tripsSinceAd"] = 0
        SaveStore.save()
