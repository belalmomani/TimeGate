extends RefCounted

# Quest progress over the saved "inspectedPois" / "completedQuests" lists. Completion is recorded once only.

static func active(site: Dictionary):
    for q in site.get("quests", []):
        if not SaveStore.data["completedQuests"].has(q.get("id", "")):
            return q
    return null


static func progress(q: Dictionary) -> Vector2i:
    var done := 0
    var ids: Array = q.get("objectivePoiIds", [])
    for id in ids:
        if SaveStore.data["inspectedPois"].has(id):
            done += 1
    return Vector2i(done, ids.size())


# Returns the quest completed by this inspection, or null.
static func inspect(site: Dictionary, poi: Dictionary):
    var pid: String = poi.get("id", "")
    if not SaveStore.data["inspectedPois"].has(pid):
        SaveStore.data["inspectedPois"].append(pid)
    var completed = null
    for q in site.get("quests", []):
        if SaveStore.data["completedQuests"].has(q.get("id", "")):
            continue
        var all_done := true
        for id in q.get("objectivePoiIds", []):
            if not SaveStore.data["inspectedPois"].has(id):
                all_done = false
        if all_done:
            SaveStore.data["completedQuests"].append(q["id"])
            completed = q
    SaveStore.save()
    return completed
