extends RefCounted

# Manual Arabic shaping + visual ordering. Used ONLY when the engine text server cannot shape text
# (Fallback server) or when the player forces it in Settings. It converts text to Arabic Presentation
# Forms (joined letters) in VISUAL order, so it must be shown with text direction forced to LTR.
# Limits: diacritics are dropped; line wrapping is done here from font metrics; LineEdit typing is not fixed.

# letter -> [isolated, final, initial, medial] (0 = form does not exist)
const FORMS := {
    0x0621: [0xFE80, 0, 0, 0],
    0x0622: [0xFE81, 0xFE82, 0, 0],
    0x0623: [0xFE83, 0xFE84, 0, 0],
    0x0624: [0xFE85, 0xFE86, 0, 0],
    0x0625: [0xFE87, 0xFE88, 0, 0],
    0x0626: [0xFE89, 0xFE8A, 0xFE8B, 0xFE8C],
    0x0627: [0xFE8D, 0xFE8E, 0, 0],
    0x0628: [0xFE8F, 0xFE90, 0xFE91, 0xFE92],
    0x0629: [0xFE93, 0xFE94, 0, 0],
    0x062A: [0xFE95, 0xFE96, 0xFE97, 0xFE98],
    0x062B: [0xFE99, 0xFE9A, 0xFE9B, 0xFE9C],
    0x062C: [0xFE9D, 0xFE9E, 0xFE9F, 0xFEA0],
    0x062D: [0xFEA1, 0xFEA2, 0xFEA3, 0xFEA4],
    0x062E: [0xFEA5, 0xFEA6, 0xFEA7, 0xFEA8],
    0x062F: [0xFEA9, 0xFEAA, 0, 0],
    0x0630: [0xFEAB, 0xFEAC, 0, 0],
    0x0631: [0xFEAD, 0xFEAE, 0, 0],
    0x0632: [0xFEAF, 0xFEB0, 0, 0],
    0x0633: [0xFEB1, 0xFEB2, 0xFEB3, 0xFEB4],
    0x0634: [0xFEB5, 0xFEB6, 0xFEB7, 0xFEB8],
    0x0635: [0xFEB9, 0xFEBA, 0xFEBB, 0xFEBC],
    0x0636: [0xFEBD, 0xFEBE, 0xFEBF, 0xFEC0],
    0x0637: [0xFEC1, 0xFEC2, 0xFEC3, 0xFEC4],
    0x0638: [0xFEC5, 0xFEC6, 0xFEC7, 0xFEC8],
    0x0639: [0xFEC9, 0xFECA, 0xFECB, 0xFECC],
    0x063A: [0xFECD, 0xFECE, 0xFECF, 0xFED0],
    0x0641: [0xFED1, 0xFED2, 0xFED3, 0xFED4],
    0x0642: [0xFED5, 0xFED6, 0xFED7, 0xFED8],
    0x0643: [0xFED9, 0xFEDA, 0xFEDB, 0xFEDC],
    0x0644: [0xFEDD, 0xFEDE, 0xFEDF, 0xFEE0],
    0x0645: [0xFEE1, 0xFEE2, 0xFEE3, 0xFEE4],
    0x0646: [0xFEE5, 0xFEE6, 0xFEE7, 0xFEE8],
    0x0647: [0xFEE9, 0xFEEA, 0xFEEB, 0xFEEC],
    0x0648: [0xFEED, 0xFEEE, 0, 0],
    0x0649: [0xFEEF, 0xFEF0, 0, 0],
    0x064A: [0xFEF1, 0xFEF2, 0xFEF3, 0xFEF4],
}

# lam + alef variants -> [isolated, final] ligature
const LAM_ALEF := {
    0x0622: [0xFEF5, 0xFEF6],
    0x0623: [0xFEF7, 0xFEF8],
    0x0625: [0xFEF9, 0xFEFA],
    0x0627: [0xFEFB, 0xFEFC],
}

const MIRROR := {"(": ")", ")": "(", "[": "]", "]": "[", "{": "}", "}": "{", "<": ">", ">": "<", "«": "»", "»": "«"}


# arabicMode: 0 = MANUAL (default: we shape the text ourselves), 1 = AUTO (manual only if the engine cannot shape),
# 2 = ENGINE (trust the engine text server).
static func active() -> bool:
    var mode := int(SaveStore.data.get("arabicMode", 0))
    if mode == 0:
        return true
    if mode == 2:
        return false
    var ts := TextServerManager.get_primary_interface()
    return ts == null or not ts.has_feature(TextServer.FEATURE_SHAPING)


# Logical text -> joined presentation forms (still logical order). Diacritics/tatweel are dropped.
static func shape(s: String) -> String:
    var chars: Array = []
    for ch in s:
        var c: int = ch.unicode_at(0)
        if (c >= 0x064B and c <= 0x065F) or c == 0x0640:
            continue
        chars.append(c)
    var out := ""
    var n := chars.size()
    var i := 0
    var prev_joins := false
    while i < n:
        var c: int = chars[i]
        if not FORMS.has(c):
            out += String.chr(c)
            prev_joins = false
            i += 1
            continue
        var f: Array = FORMS[c]
        if c == 0x0644 and i + 1 < n and LAM_ALEF.has(chars[i + 1]):
            var lig: Array = LAM_ALEF[chars[i + 1]]
            out += String.chr(lig[1] if prev_joins else lig[0])
            prev_joins = false
            i += 2
            continue
        var can_join_next: bool = f[2] != 0
        var next_connects := false
        if can_join_next and i + 1 < n:
            var nc: int = chars[i + 1]
            next_connects = FORMS.has(nc) and nc != 0x0621
        var form: int = f[0]
        if prev_joins and next_connects and f[3] != 0:
            form = f[3]
        elif prev_joins and f[1] != 0:
            form = f[1]
        elif next_connects and f[2] != 0:
            form = f[2]
        out += String.chr(form)
        prev_joins = can_join_next and (form == f[2] or form == f[3])
        i += 1
    return out


# 0 = RTL strong (Arabic), 1 = LTR strong (Latin letters/digits), 2 = neutral
static func _cls(c: int) -> int:
    if (c >= 0x0600 and c <= 0x06FF) or (c >= 0xFB50 and c <= 0xFDFF) or (c >= 0xFE70 and c <= 0xFEFF):
        return 0
    if (c >= 0x30 and c <= 0x39) or (c >= 0x41 and c <= 0x5A) or (c >= 0x61 and c <= 0x7A) or (c >= 0xC0 and c <= 0x24F):
        return 1
    return 2


static func _reverse_rtl(s: String) -> String:
    var out := ""
    for i in range(s.length() - 1, -1, -1):
        var ch := s.substr(i, 1)
        out += MIRROR.get(ch, ch)
    return out


# Logical (shaped) paragraph with base direction RTL -> visual left-to-right string.
static func visual(s: String) -> String:
    var runs: Array = []   # [is_ltr: bool, text: String]
    var cur := ""
    var cur_ltr := false
    var pending := ""
    for ch in s:
        var cls := _cls(ch.unicode_at(0))
        if cls == 2:
            pending += ch
            continue
        var is_ltr := cls == 1
        if cur == "":
            cur_ltr = is_ltr
            cur = pending + ch
            pending = ""
        elif is_ltr == cur_ltr:
            cur += pending + ch
            pending = ""
        elif cur_ltr:
            runs.append([true, cur])
            cur = pending + ch
            cur_ltr = false
            pending = ""
        else:
            runs.append([false, cur + pending])
            cur = ch
            cur_ltr = true
            pending = ""
    if cur != "":
        if cur_ltr:
            runs.append([true, cur])
            if pending != "":
                runs.append([false, pending])
        else:
            runs.append([false, cur + pending])
    elif pending != "":
        runs.append([false, pending])
    var out := ""
    for i in range(runs.size() - 1, -1, -1):
        var r: Array = runs[i]
        out += r[1] if r[0] else _reverse_rtl(r[1])
    return out


# One-line convenience.
static func line(s: String) -> String:
    return visual(shape(s))


# Wraps logical text to max_w pixels using font metrics, shaping and ordering each line.
static func wrapped(s: String, font: Font, size: int, max_w: float) -> String:
    var out: Array = []
    for para in s.split("\n"):
        var cur := ""
        for w in para.split(" "):
            var cand: String = w if cur == "" else cur + " " + w
            if max_w > 0.0 and cur != "" and font.get_string_size(line(cand), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w:
                out.append(line(cur))
                cur = w
            else:
                cur = cand
        out.append(line(cur))
    return "\n".join(out)
