class PrefabPiece
{
    string kind;
    double x, y, z;
    double pitch, yaw, roll;
    double sx, sy, sz;
}

bool looseReplacementActive;
array<int> looseOriginals, looseCopies, looseExpectedSelection;
array<PrefabPiece> loosePoses;
string loosePrefabSnapshot;

bool IsOrdinaryGeometry(const string &in kind)
{
    return kind.findFirst("BP_Ramp_") == 0 || kind.findFirst("BP_Prim_") == 0 ||
           kind.findFirst("BP_Track_") == 0 || kind.findFirst("BP_Pipe_") == 0 ||
           kind.findFirst("BP_GlossyRed_") == 0 ||
           kind.findFirst("Bevel_Rail") == 0 || kind == "MP_FlatGlassPlane_C";
}

bool CanRecreatePrefabClass(const string &in kind)
{
    // These are visible editor pieces that use the same mesh/prefab workflow.
    // Keep the narrower duplicate-deletion rules separate.
    return IsOrdinaryGeometry(kind) ||
           kind.findFirst("Bevel_") == 0 || kind.findFirst("BP_Bevel_") == 0 ||
           kind.findFirst("BP_Bowl_") == 0 ||
           kind.findFirst("MP_RoundedGlassPlane") == 0 ||
           kind.findFirst("MP_SM_") == 0 || kind.findFirst("MP_ShallowBowl") == 0 ||
           kind == "MP_TunnelHalf_C" || kind == "MP_RoundedBumper_C" ||
           kind == "MP_FlatRing_C" || kind == "MP_RoundedTorus_C" ||
           kind == "MP_Cone_C" || kind == "MP_Pyramid_C" || kind == "BP_Misc_Pinched1_C";
}

bool ReadPrefabPiece(int id, PrefabPiece@ piece)
{
    piece.kind = Editor::PieceClass(id);
    // Gameplay objects and links to other actors do not survive a prefab round trip.
    return CanRecreatePrefabClass(piece.kind) && Editor::GetLocation(id, piece.x, piece.y, piece.z) &&
           Editor::GetRotation(id, piece.pitch, piece.yaw, piece.roll) &&
           Editor::GetScale(id, piece.sx, piece.sy, piece.sz);
}

bool ReadPrefabPieces(const array<int> &in ids, array<PrefabPiece> &out pieces)
{
    pieces.resize(ids.length());
    for (uint i = 0; i < ids.length(); i++)
        if (!ReadPrefabPiece(ids[i], pieces[i])) return false;
    return true;
}

int PrefabItemEnd(const string &in data, int start)
{
    bool quoted = false;
    int depth = 0;
    for (uint i = uint(start); i < data.length(); i++)
    {
        uint8 ch = data[i];
        if (quoted)
        {
            if (ch == 92) i++;
            else if (ch == 34) quoted = false;
        }
        else if (ch == 34) quoted = true;
        else if (ch == 123) depth++;
        else if (ch == 125 && --depth == 0) return int(i);
    }
    return -1;
}

void DeletePrefabPieces(const array<int> &in ids)
{
    array<string> noClasses;
    array<double> noTransforms;
    Editor::ReplacePieces(ids, noClasses, noTransforms, false);
}

double AngleDifference(double left, double right)
{
    double difference = Math::abs(left - right) % 360.0;
    return difference > 180.0 ? 360.0 - difference : difference;
}

bool SamePrefabPose(const PrefabPiece &in original, const PrefabPiece &in copy,
                      double dx, double dy, double dz)
{
    return copy.kind == original.kind &&
           Math::abs(copy.x + dx - original.x) <= .05 && Math::abs(copy.y + dy - original.y) <= .05 &&
           Math::abs(copy.z + dz - original.z) <= .05 &&
           AngleDifference(copy.pitch, original.pitch) <= .05 && AngleDifference(copy.yaw, original.yaw) <= .05 &&
           AngleDifference(copy.roll, original.roll) <= .05 &&
           Math::abs(copy.sx - original.sx) <= .0001 && Math::abs(copy.sy - original.sy) <= .0001 &&
           Math::abs(copy.sz - original.sz) <= .0001;
}

bool SamePrefabLayout(const array<PrefabPiece> &in originals, const array<PrefabPiece> &in copies,
                        double dx, double dy, double dz)
{
    array<bool> matched(copies.length(), false);
    for (uint i = 0; i < originals.length(); i++)
    {
        bool found = false;
        for (uint j = 0; j < copies.length(); j++)
        {
            if (matched[j] || !SamePrefabPose(originals[i], copies[j], dx, dy, dz)) continue;
            matched[j] = true;
            found = true;
            break;
        }
        if (!found) return false;
    }
    return true;
}

void CleanupTemporaryCreatorPrefabs()
{
    array<string>@ files = Prefabs::List();
    for (uint i = 0; i < files.length(); i++)
    {
        const string file = files[i];
        if (file.findFirst(temporaryMaterialPrefix) != 0 || !Prefabs::ValidName(file)) continue;
        string reply;
        if (!Prefabs::Delete(file, reply)) Log::Info(reply);
    }
}

void DeleteTemporaryPrefab(const string &in name)
{
    string reply;
    if (!Prefabs::Delete(name, reply)) Log::Info(reply);
}

string ReadPlacedSnapshot(const string &in name, uint count)
{
    string reply;
    if (!Prefabs::Save(name, true, reply))
    {
        Log::Info(reply);
        return "";
    }
    string data = Prefabs::Read(name);
    return Json::Count(data, "items") == int(count) ? data : "";
}

void CancelPrefabRecreation(const array<int> &in originals, const array<int> &in spawned,
                               const string &in prefab, const string &in reason)
{
    array<int> discard;
    for (uint i = 0; i < spawned.length(); i++)
        if (originals.find(spawned[i]) < 0) discard.insertLast(spawned[i]);
    if (!discard.isEmpty()) DeletePrefabPieces(discard);
    array<int>@ remaining = Editor::Pieces();
    for (uint i = 0; i < discard.length(); i++)
        if (remaining.find(discard[i]) >= 0)
        {
            DeleteTemporaryPrefab(prefab);
            materialPrefabStatus.text = reason + " Some temporary copies remain.";
            return;
        }
    Editor::Select(originals);
    DeleteTemporaryPrefab(prefab);
    materialPrefabStatus.text = reason + " The originals are still in place.";
}

bool AlignPrefabPieces(const array<int> &in originals, const array<PrefabPiece> &in targets,
                         const array<int> &in spawned)
{
    array<PrefabPiece> copies;
    if (spawned.length() != targets.length() || !ReadPrefabPieces(spawned, copies))
        return false;
    double dx = 0, dy = 0, dz = 0;
    for (uint i = 0; i < copies.length(); i++)
    {
        dx += targets[i].x - copies[i].x;
        dy += targets[i].y - copies[i].y;
        dz += targets[i].z - copies[i].z;
    }
    dx /= copies.length();
    dy /= copies.length();
    dz /= copies.length();
    if (!SamePrefabLayout(targets, copies, dx, dy, dz))
        return false;

    array<int>@ selected = Editor::Selection();
    bool exactSelection = selected.length() == spawned.length();
    for (uint i = 0; i < spawned.length() && exactSelection; i++)
        exactSelection = selected.find(spawned[i]) >= 0 && originals.find(spawned[i]) < 0;
    return exactSelection && Editor::MoveSelection(dx, dy, dz) &&
           ReadPrefabPieces(spawned, copies) && SamePrefabLayout(targets, copies, 0, 0, 0);
}

bool CommitPrefabPieces(const array<int> &in originals, const array<int> &in spawned, array<int> &out finished)
{
    array<int> remove = originals;
    finished = spawned;
    DeletePrefabPieces(remove);
    array<int>@ remaining = Editor::Pieces();
    Editor::Select(finished);
    for (uint i = 0; i < remove.length(); i++)
        if (remaining.find(remove[i]) >= 0) return false;
    for (uint i = 0; i < finished.length(); i++)
        if (remaining.find(finished[i]) < 0) return false;
    return true;
}

bool ReadPrefabItemStates(const string &in data, array<string> &out states)
{
    int count = Json::Count(data, "items");
    int cursor = data.findFirst("\"items\"");
    if (count < 2 || cursor < 0) return false;
    for (int i = 0; i < count; i++)
    {
        int start = data.findFirst("{", cursor);
        int end = start < 0 ? -1 : PrefabItemEnd(data, start);
        if (end < 0) return false;
        string item = data.substr(start, end + 1 - start);
        int key = item.findFirst("\"transform\"");
        int value = key < 0 ? -1 : item.findFirst("{", key);
        int transformEnd = value < 0 ? -1 : PrefabItemEnd(item, value);
        if (transformEnd < 0) return false;
        // World transforms are checked separately. Compare the serialized piece fields around them.
        states.insertLast(item.substr(0, value) + item.substr(transformEnd + 1));
        cursor = end + 1;
    }
    return true;
}

bool SamePrefabItemStates(const string &in before, const string &in after)
{
    array<string> expected, actual;
    if (!ReadPrefabItemStates(before, expected) || !ReadPrefabItemStates(after, actual) ||
        expected.length() != actual.length()) return false;
    expected.sortAsc();
    actual.sortAsc();
    return expected == actual;
}

bool SamePieceSelection(const array<int> &in first, const array<int> &in second)
{
    if (first.length() != second.length()) return false;
    array<int> orderedFirst = first, orderedSecond = second;
    orderedFirst.sortAsc();
    orderedSecond.sortAsc();
    return orderedFirst == orderedSecond;
}

bool IsSinglePrefabGroup(const array<int> &in ids)
{
    if (ids.length() < 2) return false;
    array<int> first = {ids[0]};
    Editor::Select(first);
    bool isGroup = SamePieceSelection(ids, Editor::Selection());
    if (!isGroup) Editor::Select(ids);
    return isGroup;
}

void ResetLooseReplacement()
{
    looseReplacementActive = false;
    looseOriginals.resize(0);
    looseCopies.resize(0);
    looseExpectedSelection.resize(0);
    loosePoses.resize(0);
    loosePrefabSnapshot = "";
}

string IsolatePlacedPrefabPiece(uint index)
{
    PrefabPiece pose = loosePoses[index];
    string material = Editor::GetMaterial(looseOriginals[index]);
    string chosen, chosenState;
    int list = loosePrefabSnapshot.findFirst("[", loosePrefabSnapshot.findFirst("\"items\""));
    int cursor = list + 1;
    for (uint i = 0; i < looseOriginals.length(); i++)
    {
        int start = loosePrefabSnapshot.findFirst("{", cursor);
        int end = start < 0 ? -1 : PrefabItemEnd(loosePrefabSnapshot, start);
        if (end < 0) return "";
        cursor = end + 1;
        string field = "items." + i;
        string kind = Json::String(loosePrefabSnapshot, field + ".class");
        string finish = Json::String(loosePrefabSnapshot, field + ".meshes.0.materials.0");
        if (kind.substr(kind.findLast(".") + 1) != pose.kind ||
            finish.substr(finish.findLast(".") + 1) != material) continue;
        string item = loosePrefabSnapshot.substr(start, cursor - start);
        int transform = item.findFirst("{", item.findFirst("\"transform\""));
        int transformEnd = transform < 0 ? -1 : PrefabItemEnd(item, transform);
        if (transformEnd < 0) return "";
        string state = item.substr(0, transform) + item.substr(transformEnd + 1);
        // The host does not expose which exported record belonged to a given actor.
        // Identical records can be interchanged. Leave ambiguous properties alone.
        if (chosen != "" && state != chosenState) return "";
        chosenState = state;
        chosen = item.substr(0, transform) + "{\"location\":[0,0,0],\"rotation\":[" +
                 pose.pitch + "," + pose.yaw + "," + pose.roll + "],\"scale\":[" +
                 pose.sx + "," + pose.sy + "," + pose.sz + "]}" + item.substr(transformEnd + 1);
    }
    if (chosen == "") return "";
    return "{\"format\":\"BallestPrefab\",\"version\":1,\"group\":{\"rotation\":[0,0,0],\"scale\":[1,1,1]},\"items\":[" +
           chosen + "," + chosen + "]}";
}


bool BeginDeconstruction(const array<int> &in selection)
{
    if (!ReadPrefabPieces(selection, loosePoses))
    {
        materialPrefabStatus.text = "At least one piece cannot be safely deconstructed.";
        return false;
    }
    string file = NewCreatorPrefabName(temporaryMaterialPrefix);
    loosePrefabSnapshot = ReadPlacedSnapshot(file, selection.length());
    if (loosePrefabSnapshot == "")
    {
        materialPrefabStatus.text = "Could not read the placed prefab.";
        return false;
    }
    DeleteTemporaryPrefab(file);
    looseOriginals = selection;
    looseExpectedSelection = selection;
    looseReplacementActive = true;
    materialPrefabStatus.text = "Preparing " + selection.length() + " separate pieces...";
    return true;
}

int PrepareLooseCopy(uint index)
{
    string target = IsolatePlacedPrefabPiece(index);
    if (target == "") return -1;
    string name = NewCreatorPrefabName(temporaryMaterialPrefix);
    string failure = Prefabs::Write(name, target);
    if (failure != "")
    {
        Log::Info(failure);
        return -1;
    }
    string reply;
    array<int>@ spawned = Prefabs::Spawn(name, reply);
    array<int> originals = {looseOriginals[index]};
    array<PrefabPiece> targets = {loosePoses[index], loosePoses[index]};
    string after;
    if (AlignPrefabPieces(originals, targets, spawned)) after = ReadPlacedSnapshot(name, 2);
    if (!SamePrefabItemStates(target, after))
    {
        CancelPrefabRecreation(originals, spawned, name, "Could not verify the separate copy.");
        return -1;
    }
    array<int> discard = {spawned[1]};
    DeletePrefabPieces(discard);
    array<int>@ remaining = Editor::Pieces();
    if (remaining.find(spawned[0]) < 0 || remaining.find(spawned[1]) >= 0)
    {
        CancelPrefabRecreation(originals, spawned, name, "Could not remove the temporary reference.");
        return -1;
    }
    DeleteTemporaryPrefab(name);
    return spawned[0];
}

void CancelDeconstruction(const array<int> &in selection, const string &in message)
{
    if (!looseCopies.isEmpty()) DeletePrefabPieces(looseCopies);
    Editor::Select(selection);
    ResetLooseReplacement();
    materialPrefabStatus.text = message;
}

void UpdateLooseReplacement()
{
    array<int>@ selection = Editor::Selection();
    if (!SamePieceSelection(selection, looseExpectedSelection))
    {
        CancelDeconstruction(selection, "Selection changed. The original pieces remain in place.");
        return;
    }

    uint index = looseCopies.length();
    if (index < looseOriginals.length())
    {
        PrefabPiece pose;
        int copy = ReadPrefabPiece(looseOriginals[index], pose) &&
                   SamePrefabPose(loosePoses[index], pose, 0, 0, 0) ? PrepareLooseCopy(index) : -1;
        if (copy < 0)
        {
            CancelDeconstruction(looseOriginals, "Could not verify every piece. The originals remain in place.");
            return;
        }
        looseCopies.insertLast(copy);
        looseExpectedSelection = Editor::Selection();
        return;
    }

    array<PrefabPiece> originals, copies;
    if (!ReadPrefabPieces(looseOriginals, originals) || !ReadPrefabPieces(looseCopies, copies) ||
        !SamePrefabLayout(loosePoses, originals, 0, 0, 0) || !SamePrefabLayout(loosePoses, copies, 0, 0, 0))
    {
        CancelDeconstruction(looseOriginals, "A piece moved or disappeared. No originals were replaced.");
        return;
    }

    array<int> finished;
    bool committed = CommitPrefabPieces(looseOriginals, looseCopies, finished);
    ResetLooseReplacement();
    materialPrefabStatus.text = committed ? "Deconstructed " + finished.length() + " pieces in place." :
        "The deconstruction was incomplete. Use the editor's undo history to revert.";
}
