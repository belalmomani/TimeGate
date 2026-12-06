extends RefCounted

# Offline, pre-written dialogue. Answers come only from reviewed pack data — never invented.

static func normalize(s: String) -> String:
    var out := ""
    for ch in s.to_lower():
        var code: int = ch.unicode_at(0)
        if (code >= 0x064B and code <= 0x065F) or code == 0x0640:
            continue
        var c: String = ch
        if c == "أ" or c == "إ" or c == "آ":
            c = "ا"
        elif c == "ة":
            c = "ه"
        elif c == "ى":
            c = "ي"
        out += c
    return out


# Returns {"topic": Dictionary or null, "text": String}.
static func answer(character: Dictionary, question: String) -> Dictionary:
    var q := normalize(question)
    var best = null
    var best_score := 0
    for t in character.get("topics", []):
        var score := 0
        for k in t.get("keywords", []):
            var kk := normalize(str(k))
            if kk != "" and q.contains(kk):
                score += 1
        if normalize(Loc.pick(t.get("question", {}))) == q:
            score += 10
        if score > best_score:
            best_score = score
            best = t
    if best != null:
        return {"topic": best, "text": Loc.pick(best.get("answer", {}))}
    return {"topic": null, "text": Loc.pick(character.get("fallback", {}))}
