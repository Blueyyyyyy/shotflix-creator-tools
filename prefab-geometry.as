class PiecePose
{
    string kind;
    double x, y, z;
    double pitch, yaw, roll;
    double sx, sy, sz;
}

bool deconstructActive, deconstructVerified;
bool looseCommitted;
array<int> looseOriginals, looseCopies, looseExpectedSelection;
array<int>@ loosePendingCopies;
array<PiecePose> loosePoses, looseCopyPoses, loosePendingPoses;
uint looseValidationIndex;
double looseStageDX, looseStageDY, looseStageDZ;
string deconstructGroupName, loosePrefabSnapshot, loosePendingFile;
int looseStartHistory;
array<int> interruptedDeconstruction, interruptedSelection;
int interruptedDeconstructionMap = -1;
array<int>@ deconstructionRemainingPieces;
PiecePose loosePendingSpawn;

bool IsOrdinaryGeometry(const string &in kind)
{
    return kind.findFirst("BP_Ramp_") == 0 || kind.findFirst("BP_Prim_") == 0 ||
           kind.findFirst("BP_Track_") == 0 || kind.findFirst("BP_Pipe_") == 0 ||
           kind.findFirst("Bevel_Rail") == 0 || kind == "MP_FlatGlassPlane_C";
}

bool CanRecreatePrefabClass(const string &in kind)
{
    // These are visible editor pieces that use the same mesh/prefab workflow.
    // Keep the narrower duplicate-deletion rules separate.
    return IsOrdinaryGeometry(kind) ||
           kind.findFirst("Bevel_") == 0 || kind.findFirst("BP_Bevel_") == 0 ||
           kind.findFirst("BP_Bowl_") == 0 || kind.findFirst("BP_GlossyRed_") == 0 ||
           kind.findFirst("MP_RoundedGlassPlane") == 0 ||
           kind.findFirst("MP_SM_") == 0 || kind.findFirst("MP_ShallowBowl") == 0 ||
           kind == "MP_TunnelHalf_C" || kind == "MP_RoundedBumper_C" ||
           kind == "MP_FlatRing_C" || kind == "MP_RoundedTorus_C" ||
           kind == "MP_Cone_C" || kind == "MP_Pyramid_C" || kind == "BP_Misc_Pinched1_C";
}

bool ReadPiecePose(int id, PiecePose@ piece)
{
    piece.kind = Editor::PieceClass(id);
    return piece.kind != "" && Editor::GetLocation(id, piece.x, piece.y, piece.z) &&
           Editor::GetRotation(id, piece.pitch, piece.yaw, piece.roll) &&
           Editor::GetScale(id, piece.sx, piece.sy, piece.sz);
}

bool ReadRecreatablePiece(int id, PiecePose@ piece)
{
    return ReadPiecePose(id, piece) && (CanRecreatePrefabClass(piece.kind) ||
           (piece.kind == "BP_Spline_C" && Json::String(Editor::CurveData(id), "bent.mesh") != ""));
}

bool ReadRecreatablePieces(const array<int> &in ids, array<PiecePose> &out pieces)
{
    pieces.resize(ids.length());
    for (uint i = 0; i < ids.length(); i++)
        if (!ReadRecreatablePiece(ids[i], pieces[i])) return false;
    return true;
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

bool SelectExportPair(int original, int helper)
{
    array<int> pair = {original, helper};
    Editor::Select(pair);
    array<int>@ selected = Editor::Selection();
    return selected.length() == 2 && selected.find(original) >= 0 && selected.find(helper) >= 0;
}

string ExportSinglePrefabPiece(const string &in name, int original, const PiecePose &in piece, bool &out usedTemporaryReference)
{
    usedTemporaryReference = false;
    // The host exports at least two pieces. Borrow a different class for export only, then
    // discard its record. Two identical records let the host place the requested piece.
    array<int>@ mapPieces = Editor::Pieces();
    int helper = -1;
    for (uint i = 0, attempts = 0; i < mapPieces.length() && i < 128 && attempts < 12; i++)
    {
        string other = Editor::PieceClass(mapPieces[i]);
        if (other == piece.kind || !IsOrdinaryGeometry(other)) continue;
        attempts++;
        if (!SelectExportPair(original, mapPieces[i])) continue;
        helper = mapPieces[i];
        break;
    }
    array<int> originalOnly = {original};
    // When the only available reference is the same shape, either export
    // record can be used if every field other than its transform matches.
    if (helper < 0)
    {
        for (uint i = 0, attempts = 0; i < mapPieces.length() && i < 128 && attempts < 6; i++)
        {
            int candidate = mapPieces[i];
            if (candidate == original || Editor::PieceClass(candidate) != piece.kind) continue;
            attempts++;
            if (!SelectExportPair(original, candidate)) continue;
            string reply;
            if (!Prefabs::Save(name, false, reply)) continue;
            string sameClass = Prefabs::Read(name);
            array<string> states;
            bool equivalent = ReadPrefabItemStates(sameClass, states) && states.length() == 2 && states[0] == states[1];
            Prefabs::Delete(name, reply);
            if (!equivalent) continue;
            int first = sameClass.findFirst("{", sameClass.findFirst("[", sameClass.findFirst("\"items\"")));
            int end = first < 0 ? -1 : PrefabItemEnd(sameClass, first);
            Editor::Select(originalOnly);
            return end < 0 ? "" : "{\"format\":\"BallestPrefab\",\"version\":1,\"items\":[" +
                sameClass.substr(first, end - first + 1) + "]}";
        }
    }
    array<int>@ temporary;
    bool helperStep = false;
    if (helper < 0)
    {
        helperStep = Editor::BeginUndoStep("Temporary prefab reference");
        if (!helperStep) return "";
        string path = "/Game/LevelEditor/PackageAssets/MultiplayerLevelEditor/ExampleObjects/BallestPieces/";
        string asset = piece.kind == "BP_Prim_Cube_C" ? "BP_Ramp_Kicker1_Short" : "BP_Prim_Cube";
        array<string> classes = {path + asset + "." + asset + "_C"};
        array<double> transform = {piece.x, piece.y, piece.z - 5000, 0, 0, 0, 1, 1, 1};
        @temporary = Editor::PlacePieces(classes, transform);
        usedTemporaryReference = temporary.length() == 1 && temporary[0] >= 0;
        if (temporary.length() == 1 && SelectExportPair(original, temporary[0])) helper = temporary[0];
    }
    string reply;
    bool saved = helper >= 0 && Prefabs::Save(name, false, reply);
    if (temporary !is null && temporary.length() != 0)
    {
        DeletePrefabPieces(temporary);
    }
    if (helperStep) Editor::EndUndoStep();
    if (temporary !is null && !temporary.isEmpty())
    {
        array<int>@ remaining = Editor::Pieces();
        for (uint i = 0; i < temporary.length(); i++)
            if (remaining.find(temporary[i]) >= 0)
            {
                if (saved) FinishTemporaryPrefab(name, "The temporary reference piece couldn't be removed.");
                else prefabStatus.text = "The temporary reference piece couldn't be removed.";
                Editor::Select(temporary);
                return "";
            }
    }
    Editor::Select(originalOnly);
    if (!saved)
    {
        prefabStatus.text = reply == "The prefab file could not be saved." ?
            "Ballest could not save the selected piece for copying." :
            "Couldn't read the selected piece for copying.";
        if (reply != "") Log::Info(reply);
        return "";
    }

    string data = Prefabs::Read(name);
    if (Json::Count(data, "items") > 2)
    {
        FinishTemporaryPrefab(name, "This selection exports additional pieces. Ungroup the pattern before copying this piece.");
        return "";
    }
    int field = data.findFirst("\"items\"");
    int list = field < 0 ? -1 : data.findFirst("[", field);
    if (list >= 0 && Json::Count(data, "items") == 2)
    {
        int first = data.findFirst("{", list);
        int firstEnd = first < 0 ? -1 : PrefabItemEnd(data, first);
        int second = firstEnd < 0 ? -1 : data.findFirst("{", firstEnd + 1);
        int secondEnd = second < 0 ? -1 : PrefabItemEnd(data, second);
        string firstClass = Json::String(data, "items.0.class");
        string secondClass = Json::String(data, "items.1.class");
        bool useFirst = firstClass.substr(firstClass.findLast(".") + 1) == piece.kind;
        bool useSecond = secondClass.substr(secondClass.findLast(".") + 1) == piece.kind;
        if (secondEnd >= 0 && useFirst != useSecond)
        {
            string item = useFirst ? data.substr(first, firstEnd + 1 - first) :
                                     data.substr(second, secondEnd + 1 - second);
            // With a single target the prefab origin can sit on the piece's own pivot.
            int location = item.findFirst("\"location\"");
            int coordinates = location < 0 ? -1 : item.findFirst("[", location);
            int coordinatesEnd = coordinates < 0 ? -1 : item.findFirst("]", coordinates);
            if (coordinatesEnd >= 0)
            {
                item = item.substr(0, coordinates + 1) + "0,0,0" + item.substr(coordinatesEnd);
                return data.substr(0, list + 1) + item + "," + item + data.substr(secondEnd + 1);
            }
        }
    }
    FinishTemporaryPrefab(name, "Couldn't isolate the selected piece for copying.");
    return "";
}

double AngleDifference(double left, double right)
{
    double difference = Math::abs(left - right) % 360.0;
    return difference > 180.0 ? 360.0 - difference : difference;
}

bool SamePrefabPose(const PiecePose &in original, const PiecePose &in copy,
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

bool SamePrefabLayout(const array<PiecePose> &in originals, const array<PiecePose> &in copies,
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
        if (file.findFirst(temporaryCreatorPrefix) != 0 || !Prefabs::ValidName(file)) continue;
        string reply;
        if (!Prefabs::Delete(file, reply)) Log::Info(reply);
    }
}

void FinishTemporaryPrefab(const string &in name, const string &in status)
{
    string reply;
    bool removed = Prefabs::Delete(name, reply);
    if (status != "") prefabStatus.text = status;
    if (!removed) prefabStatus.text = status + " A temporary prefab remains: " + name + ".";
    if (!removed) Log::Info(reply);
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

bool AlignPrefabPieces(const array<int> &in originals, const array<PiecePose> &in targets,
                         const array<int> &in spawned, bool stageImmediately = false)
{
    array<PiecePose> copies;
    if (spawned.length() != targets.length() || !ReadPrefabCopyPoses(spawned, copies))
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
    if (!exactSelection) return false;
    if (stageImmediately)
    {
        // The group's editor pivot can still be stale in the spawn frame.
        // Translate each newborn actor from its verified prefab location.
        for (uint i = 0; i < spawned.length(); i++)
            if (!Editor::SetLocation(spawned[i], copies[i].x + dx, copies[i].y + dy, copies[i].z + dz))
                return false;
        return ReadPrefabCopyPoses(spawned, copies) && SamePrefabLayout(targets, copies, 0, 0, 0);
    }
    if (!Editor::MoveSelection(dx, dy, dz) || !ReadPrefabCopyPoses(spawned, copies)) return false;
    if (SamePrefabLayout(targets, copies, 0, 0, 0)) return true;

    // A staged pair can leave its temporary reference on another editor proxy.
    if (originals.length() != 1 || spawned.length() != 2) return false;
    for (uint i = 0; i < spawned.length(); i++)
        if (!Editor::SetLocation(spawned[i], targets[i].x, targets[i].y, targets[i].z)) return false;
    return ReadPrefabCopyPoses(spawned, copies) && SamePrefabLayout(targets, copies, 0, 0, 0);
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

void ResetDeconstruction()
{
    deconstructActive = false;
    deconstructVerified = false;
    looseCommitted = false;
    @deconstructionRemainingPieces = null;
    looseValidationIndex = 0;
    looseOriginals.resize(0);
    looseCopies.resize(0);
    looseExpectedSelection.resize(0);
    @loosePendingCopies = null;
    loosePoses.resize(0);
    looseCopyPoses.resize(0);
    loosePendingPoses.resize(0);
    loosePrefabSnapshot = loosePendingFile = "";
}

bool FindStagingOffset(const array<PiecePose> &in poses,
                       double &out offsetX, double &out offsetY, double &out offsetZ)
{
    if (poses.isEmpty()) return false;
    float width, height;
    double x, y, z, dx, dy, dz;
    if (!UI::ScreenSize(width, height) ||
        !Camera::Deproject(width * .5f, height * .5f, x, y, z, dx, dy, dz)) return false;
    double centerX = 0, centerY = 0, centerZ = 0;
    for (uint i = 0; i < poses.length(); i++)
    {
        centerX += poses[i].x;
        centerY += poses[i].y;
        centerZ += poses[i].z;
    }
    double count = poses.length();
    centerX /= count;
    centerY /= count;
    centerZ /= count;
    double depth = 0;
    for (uint i = 0; i < poses.length(); i++)
    {
        PiecePose point = poses[i];
        double along = (point.x - centerX) * dx + (point.y - centerY) * dy + (point.z - centerZ) * dz;
        if (along > depth) depth = along;
    }
    const double clearance = 2400;
    offsetX = x - dx * (depth + clearance) - centerX;
    offsetY = y - dy * (depth + clearance) - centerY;
    offsetZ = z - dz * (depth + clearance) - centerZ;
    return true;
}

bool BeginDeconstruction(const array<int> &in selection)
{
    if (!ReadRecreatablePieces(selection, loosePoses))
    {
        prefabStatus.text = "At least one piece cannot be safely recreated.";
        return false;
    }
    if (!FindStagingOffset(loosePoses, looseStageDX, looseStageDY, looseStageDZ))
    {
        prefabStatus.text = "The editor camera is unavailable. Try deconstructing again.";
        return false;
    }

    deconstructGroupName = Editor::SelectionGroupName();
    string file = NewCreatorPrefabName(temporaryCreatorPrefix);
    loosePrefabSnapshot = ReadPlacedSnapshot(file, selection.length());
    if (loosePrefabSnapshot == "")
    {
        prefabStatus.text = "Could not read the placed prefab.";
        return false;
    }
    FinishTemporaryPrefab(file, "");
    looseOriginals = selection;
    Editor::Select({});
    deconstructActive = true;
    looseStartHistory = Editor::HistoryMoves();
    looseExpectedSelection = Editor::Selection();
    prefabStatus.text = "Separating " + selection.length() + " pieces...";
    return true;
}

string IsolatePlacedPrefabPiece(uint index, const string &in snapshot)
{
    PiecePose pose = loosePoses[index];
    string material = Editor::GetMaterial(looseOriginals[index]);
    string curve = pose.kind == "BP_Spline_C" ? Editor::CurveData(looseOriginals[index]) : "";
    string chosen, chosenState;
    int list = snapshot.findFirst("[", snapshot.findFirst("\"items\""));
    int cursor = list + 1;
    int count = Json::Count(snapshot, "items");
    for (int i = 0; i < count; i++)
    {
        int start = snapshot.findFirst("{", cursor);
        int end = start < 0 ? -1 : PrefabItemEnd(snapshot, start);
        if (end < 0) return "";
        cursor = end + 1;
        string field = "items." + i;
        string kind = Json::String(snapshot, field + ".class");
        string finish = Json::String(snapshot, field + ".meshes.0.materials.0");
        if (kind.substr(kind.findLast(".") + 1) != pose.kind) continue;
        if (curve != "")
        {
            if (Json::String(snapshot, field + ".properties.SplineData") != curve) continue;
        }
        else if (finish.substr(finish.findLast(".") + 1) != material) continue;
        string item = snapshot.substr(start, cursor - start);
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

void QueueDeconstructionCleanup()
{
    interruptedDeconstruction = looseCopies;
    if (loosePendingCopies !is null)
        for (uint i = 0; i < loosePendingCopies.length(); i++)
            if (loosePendingCopies[i] >= 0 && interruptedDeconstruction.find(loosePendingCopies[i]) < 0)
                interruptedDeconstruction.insertLast(loosePendingCopies[i]);
    interruptedDeconstructionMap = Host::MapNumber();
    if (loosePendingFile != "")
    {
        string reply;
        Prefabs::Delete(loosePendingFile, reply);
    }
}

void CancelDeconstruction(const array<int> &in selection, const string &in message)
{
    QueueDeconstructionCleanup();
    interruptedSelection = selection;
    ResetDeconstruction();
    prefabStatus.text = message;
}

bool PrepareDeconstructionPiece(uint index)
{
    PiecePose current;
    if (!ReadRecreatablePiece(looseOriginals[index], current) ||
        !SamePrefabPose(loosePoses[index], current, 0, 0, 0)) return false;
    PiecePose staged = loosePoses[index];
    staged.x += looseStageDX;
    staged.y += looseStageDY;
    staged.z += looseStageDZ;
    loosePendingPoses = {staged, staged};
    string snapshot = IsolatePlacedPrefabPiece(index, loosePrefabSnapshot);
    if (snapshot == "") return false;
    loosePendingFile = NewCreatorPrefabName(temporaryCreatorPrefix);
    return Prefabs::Write(loosePendingFile, snapshot) == "";
}

bool StageDeconstructionPiece()
{
    if (loosePendingCopies.length() != 2 || !ReadPiecePose(loosePendingCopies[0], loosePendingSpawn)) return false;

    // Move the intact pair so its editor pivot follows the piece before the helper is removed.
    PiecePose target = loosePendingPoses[0];
    Editor::Select(loosePendingCopies);
    if (!SamePieceSelection(loosePendingCopies, Editor::Selection())) return false;
    Editor::MoveSelection(target.x - loosePendingSpawn.x, target.y - loosePendingSpawn.y,
                          target.z - loosePendingSpawn.z);
    PiecePose aligned;
    if (ReadPiecePose(loosePendingCopies[0], aligned) && SamePrefabPose(target, aligned, 0, 0, 0)) return true;
    return AlignPrefabPieces({looseOriginals[looseCopies.length()]}, loosePendingPoses, loosePendingCopies, true);
}

bool FinishDeconstructionPiece()
{
    int id = loosePendingCopies[0], helper = loosePendingCopies[1];
    DeletePrefabPieces({helper});
    if (Editor::PieceClass(id) == "" || Editor::PieceClass(helper) != "") return false;

    PiecePose target = loosePendingPoses[0];
    PiecePose actual;
    if (!ReadRecreatablePiece(id, actual) || !SamePrefabPose(target, actual, 0, 0, 0)) return false;

    FinishTemporaryPrefab(loosePendingFile, "");
    loosePendingFile = "";
    looseCopies.insertLast(id);
    looseCopyPoses.insertLast(actual);
    @loosePendingCopies = null;
    return true;
}

bool StepLooseDeconstruction()
{
    if (loosePendingFile == "") return PrepareDeconstructionPiece(looseCopies.length());
    if (loosePendingCopies is null)
    {
        // Keep the native result before doing any more work. The spawn has
        // its own history entry and may use most of this callback's budget.
        string reply;
        @loosePendingCopies = Prefabs::Spawn(loosePendingFile, reply);
        return true;
    }

    bool step = Editor::BeginUndoStep("Place separated prefab piece");
    bool done = step && StageDeconstructionPiece() && FinishDeconstructionPiece();
    if (step) Editor::EndUndoStep();
    return done;
}

void InterruptDeconstruction()
{
    // Once the game starts a test, wait for the editable map before removing copies.
    // The original group has not been removed from a pending deconstruction.
    if (!looseCommitted) QueueDeconstructionCleanup();
    ResetDeconstruction();
    prefabStatus.text = "Deconstruction canceled because editing stopped.";
}

void CleanInterruptedDeconstruction()
{
    if (interruptedDeconstructionMap < 0) return;
    if (interruptedDeconstructionMap != Host::MapNumber())
    {
        interruptedDeconstruction.resize(0);
        interruptedSelection.resize(0);
        interruptedDeconstructionMap = -1;
        return;
    }
    if (interruptedDeconstruction.isEmpty())
    {
        interruptedDeconstructionMap = -1;
        if (!interruptedSelection.isEmpty()) Editor::Select(interruptedSelection);
        interruptedSelection.resize(0);
        return;
    }
    array<int> batch;
    for (int i = int(interruptedDeconstruction.length()) - 1; i >= 0 && batch.length() < 4; i--)
    {
        int id = interruptedDeconstruction[i];
        if (Editor::PieceClass(id) == "") interruptedDeconstruction.removeAt(i);
        else batch.insertLast(id);
    }
    if (!batch.isEmpty()) DeletePrefabPieces(batch);
}

string CreatorUndoHint(uint steps)
{
    return steps == 1 ? " Press Ctrl+Z once to undo." : " Press Ctrl+Z " + steps + " times in a row to undo the full edit. The editor may show temporary copies between presses.";
}

bool VerifyLooseDeconstruction()
{
    Editor::Select(looseCopies);
    string file = NewCreatorPrefabName(temporaryCreatorPrefix);
    string snapshot = ReadPlacedSnapshot(file, looseCopies.length());
    FinishTemporaryPrefab(file, "");
    Editor::Select({});
    looseExpectedSelection = Editor::Selection();
    return SamePrefabItemStates(loosePrefabSnapshot, snapshot);
}

bool ReplacementAtTarget()
{
    for (uint i = 0; i < looseCopies.length(); i++)
    {
        double x, y, z;
        if (!Editor::GetLocation(looseCopies[i], x, y, z) ||
            Math::abs(x - (looseCopyPoses[i].x - looseStageDX)) > .08 ||
            Math::abs(y - (looseCopyPoses[i].y - looseStageDY)) > .08 ||
            Math::abs(z - (looseCopyPoses[i].z - looseStageDZ)) > .08) return false;
    }
    return true;
}

void UpdateDeconstruction()
{
    array<int>@ selection = Editor::Selection();
    array<int>@ expected = loosePendingCopies is null || loosePendingCopies.length() != 2 ?
                          looseExpectedSelection : loosePendingCopies;
    if (!looseCommitted && (!SamePieceSelection(selection, expected) || looseStartHistory != Editor::HistoryMoves()))
    {
        CancelDeconstruction(selection, "Selection or undo history changed. The original pieces remain in place.");
        return;
    }
    if (looseCopies.length() < looseOriginals.length())
    {
        if (!StepLooseDeconstruction())
        {
            CancelDeconstruction(looseOriginals, "Could not verify every piece. The original group remains.");
            return;
        }
        if (loosePendingCopies !is null)
        {
            if (loosePendingCopies.length() != 2)
                CancelDeconstruction(looseOriginals, "Could not place a separated piece. The original group remains.");
            return;
        }
        if (!selection.isEmpty() || !Editor::Selection().isEmpty()) Editor::Select({});
        looseExpectedSelection.resize(0);
        if (looseCopies.length() % 8 == 0)
            prefabStatus.text = "Separated " + looseCopies.length() + " of " + looseOriginals.length() + " pieces...";
        return;
    }
    if (!deconstructVerified)
    {
        prefabStatus.text = "Checking the separated pieces...";
        deconstructVerified = VerifyLooseDeconstruction();
        if (!deconstructVerified)
            CancelDeconstruction(looseOriginals, "Could not verify the deconstructed prefab. The original group remains.");
        return;
    }
    if (looseValidationIndex < looseOriginals.length())
    {
        double until = Host::Time() + .005;
        while (looseValidationIndex < looseOriginals.length() && Host::Time() < until)
        {
            uint i = looseValidationIndex;
            PiecePose original, copy;
            if (!ReadRecreatablePiece(looseOriginals[i], original) || !ReadRecreatablePiece(looseCopies[i], copy) ||
                !SamePrefabPose(loosePoses[i], original, 0, 0, 0) ||
                !SamePrefabPose(looseCopyPoses[i], copy, 0, 0, 0))
            {
                CancelDeconstruction(looseOriginals, "A piece moved or disappeared. No originals were replaced.");
                return;
            }
            looseValidationIndex++;
        }
        return;
    }
    if (!looseCommitted)
    {
        bool step = Editor::BeginUndoStep("Deconstruct prefab");
        Editor::Select(looseCopies);
        if (!step || !SamePieceSelection(looseCopies, Editor::Selection()) ||
            !Editor::MoveSelection(-looseStageDX, -looseStageDY, -looseStageDZ) || !ReplacementAtTarget())
        {
            CancelDeconstruction(looseOriginals, "Could not align the replacement. The originals remain in place.");
            if (step) Editor::EndUndoStep();
            return;
        }
        for (uint i = 0; i < looseCopyPoses.length(); i++)
        {
            looseCopyPoses[i].x -= looseStageDX;
            looseCopyPoses[i].y -= looseStageDY;
            looseCopyPoses[i].z -= looseStageDZ;
        }
        DeletePrefabPieces(looseOriginals);
        Editor::EndUndoStep();
        looseCommitted = true;
        return;
    }
    if (deconstructionRemainingPieces is null)
    {
        @deconstructionRemainingPieces = Editor::Pieces();
        return;
    }
    array<int> finished = looseCopies;
    Editor::Select(finished);
    bool committed = true;
    for (uint i = 0; i < looseOriginals.length() && committed; i++)
        committed = deconstructionRemainingPieces.find(looseOriginals[i]) < 0 &&
                    deconstructionRemainingPieces.find(finished[i]) >= 0;
    if (committed) RememberDeconstruction(finished, deconstructGroupName);
    ResetDeconstruction();
    prefabStatus.text = committed ? "Deconstructed " + finished.length() + " pieces in place." + CreatorUndoHint(2 * finished.length() + 2) :
        "Deconstruction was incomplete. Use the editor's undo history to revert.";
}

UI::Window@ pasteNotice;
UI::Text@ pasteNoticeText;
double pasteNoticeUntil;
int pasteNoticeHistory;

void ShowPasteUndo(uint steps)
{
    if (pasteNotice is null)
    {
        @pasteNotice = UI::CreateWindow();
        pasteNotice.SetAnchor(.5f, .12f);
        pasteNotice.SetPivot(.5f, 0);
        pasteNotice.SetBlocksClicks(false);
        pasteNotice.SetPadding(12, 8);
        pasteNotice.SetBackground(.014f, .021f, .030f, .97f);
        @pasteNoticeText = pasteNotice.AddText("", 15);
        pasteNoticeText.SetWidth(440);
        pasteNoticeText.SetWrap(true);
    }
    pasteNoticeText.text = "Group paste repaired." + CreatorUndoHint(steps);
    pasteNoticeUntil = Host::Time() + 6;
    pasteNoticeHistory = Editor::HistoryMoves();
    pasteNotice.visible = true;
}

array<int> pasteSource, beforePaste;
class RepairedPaste
{
    array<int> pieces;
    double offset;
}
array<RepairedPaste> repairedPastes;
array<PiecePose> pastePoses;
int pasteMap = -1;
double pasteUntil, pasteOffset;

string pasteSnapshot, pasteFile;
array<int> pasteOriginal, pasteReplacement;
int pastePhase;
double pasteShift;

void RememberRepairedPaste(const array<int> &in pieces)
{
    RepairedPaste copy;
    copy.pieces = pieces;
    copy.offset = pasteShift;
    repairedPastes.insertLast(copy);
}

// Undo can remove the most recent copy and select the preceding one.
// Reuse the vacant slot, and only accept groups created by this copy action.
bool FindPastePosition(const array<int> &in prior)
{
    pasteOffset = 0;
    bool known = SamePieceSelection(pasteSource, prior);
    for (uint i = 0; i < repairedPastes.length(); i++)
    {
        RepairedPaste@ copy = repairedPastes[i];
        if (beforePaste.find(copy.pieces[0]) < 0) continue;
        if (copy.offset > pasteOffset) pasteOffset = copy.offset;
        if (!known && SamePieceSelection(copy.pieces, prior)) known = true;
    }
    return known;
}

void FinishPasteRepair(bool success)
{
    if (!success && !pasteReplacement.isEmpty()) DeletePrefabPieces(pasteReplacement);
    if (!success) Editor::Select(pasteOriginal);
    FinishTemporaryPrefab(pasteFile, "");
    pastePhase = 0;
    pasteReplacement.resize(0);
}

void UpdatePasteRepair()
{
    string reply;
    if ((pastePhase <= 2 && !SamePieceSelection(pasteOriginal, Editor::Selection())) ||
        (pastePhase >= 3 && !SamePieceSelection(pasteReplacement, Editor::Selection())))
    {
        if (!pasteReplacement.isEmpty()) DeletePrefabPieces(pasteReplacement);
        FinishPasteRepair(true);
        return;
    }
    if (pastePhase == 1)
    {
        string pasted = ReadPlacedSnapshot(pasteFile, pasteOriginal.length());
        if (pasted == "" || SamePrefabItemStates(pasteSnapshot, pasted))
        {
            if (pasted != "" && Editor::MoveSelection(0, pasteShift, 0))
            {
                RememberRepairedPaste(pasteOriginal);
                ShowPasteUndo(2);
            }
            FinishPasteRepair(true);
            return;
        }
        if (Prefabs::Write(pasteFile, pasteSnapshot) != "")
        {
            FinishPasteRepair(false);
            return;
        }
        pastePhase = 2;
        return;
    }
    if (pastePhase == 2)
    {
        pasteReplacement = Prefabs::Spawn(pasteFile, reply);
        if (pasteReplacement.length() != pasteOriginal.length())
        {
            FinishPasteRepair(false);
            return;
        }
        pastePhase = 3;
        return;
    }
    if (pastePhase == 3)
    {
        array<PiecePose> poses;
        if (!ReadPrefabCopyPoses(pasteReplacement, poses))
        {
            FinishPasteRepair(false);
            return;
        }
        double dx = 0, dy = 0, dz = 0;
        for (uint i = 0; i < poses.length(); i++)
        {
            dx += pastePoses[i].x - poses[i].x;
            dy += pastePoses[i].y - poses[i].y;
            dz += pastePoses[i].z - poses[i].z;
        }
        double count = poses.length();
        if (!Editor::MoveSelection(dx / count, dy / count + pasteShift, dz / count))
        {
            FinishPasteRepair(false);
            return;
        }
        pastePhase = 4;
        return;
    }
    array<PiecePose> aligned;
    if (!ReadPrefabCopyPoses(pasteReplacement, aligned) ||
        !SamePrefabLayout(pastePoses, aligned, 0, -pasteShift, 0) ||
        !SamePrefabItemStates(pasteSnapshot, ReadPlacedSnapshot(pasteFile, aligned.length())))
    {
        FinishPasteRepair(false);
        return;
    }
    DeletePrefabPieces(pasteOriginal);
    Editor::Select(pasteReplacement);
    RememberRepairedPaste(pasteReplacement);
    ShowPasteUndo(5);
    FinishPasteRepair(true);
}

void ObserveGroupPaste(bool editing)
{
    if (pasteNotice !is null && pasteNotice.visible &&
        (!editing || pasteMap != Host::MapNumber() || Editor::HistoryMoves() != pasteNoticeHistory ||
         Host::Time() >= pasteNoticeUntil))
        pasteNotice.visible = false;
    if (pastePhase != 0)
    {
        if (editing && pasteMap == Host::MapNumber()) UpdatePasteRepair();
        else
        {
            if (pasteMap == Host::MapNumber() && Editor::IsOpen() && !pasteReplacement.isEmpty())
                DeletePrefabPieces(pasteReplacement);
            FinishTemporaryPrefab(pasteFile, "");
            pastePhase = 0;
            pasteReplacement.resize(0);
        }
        return;
    }
    if (!editing || Plugins::ManagerShown() || Editor::Typing() || (kitOpen && kit.hovered))
    {
        pasteUntil = 0;
        if (!editing) pasteSource.resize(0);
        return;
    }
    bool ctrl = Input::Down(Input::Key(17)) && !Input::Down(Input::Key(16)) && !Input::Down(Input::Key(18));
    if (ctrl && Input::Pressed(Input::Key(67)))
    {
        pasteSnapshot = "";
        pasteUntil = pasteOffset = 0;
        repairedPastes.resize(0);
        pasteSource = Editor::Selection();
        pasteMap = Host::MapNumber();
        if (pasteSource.length() < 2 || pasteSource.length() > 100 || Editor::SelectionGroupName() == "")
            pasteSource.resize(0);
        pastePoses.resize(pasteSource.length());
        for (uint i = 0; i < pasteSource.length(); i++)
            if (!ReadPiecePose(pasteSource[i], pastePoses[i]))
            {
                pasteSource.resize(0);
                return;
            }
    }
    if (pasteSource.isEmpty() || pasteMap != Host::MapNumber()) return;
    if (ctrl && Input::Pressed(Input::Key(86)))
    {
        pasteUntil = 0;
        pasteSnapshot = "";
        beforePaste = Editor::Pieces();
        array<int>@ prior = Editor::Selection();
        bool restoreSelection = !SamePieceSelection(pasteSource, prior);
        if (!FindPastePosition(prior)) return;
        for (uint i = 0; i < pasteSource.length(); i++)
        {
            PiecePose source;
            if (beforePaste.find(pasteSource[i]) < 0 || !ReadPiecePose(pasteSource[i], source) ||
                !SamePrefabPose(pastePoses[i], source, 0, 0, 0)) return;
        }
        // Repeated pastes leave the last copy selected. Export the actual source, then restore that copy.
        if (restoreSelection) Editor::Select(pasteSource);
        if (!SamePieceSelection(pasteSource, Editor::Selection()) || Editor::SelectionGroupName() == "")
        {
            if (restoreSelection) Editor::Select(prior);
            return;
        }
        string file = NewCreatorPrefabName(temporaryCreatorPrefix);
        pasteSnapshot = ReadPlacedSnapshot(file, pasteSource.length());
        if (restoreSelection) Editor::Select(prior);
        FinishTemporaryPrefab(file, "");
        if (pasteSnapshot == "") return;
        pasteUntil = Host::Time() + 2.5;
        return;
    }
    if (pasteUntil <= Host::Time()) return;
    array<int>@ selected = Editor::Selection();
    if (selected.length() != pasteSource.length() || Editor::SelectionGroupName() == "") return;
    for (uint i = 0; i < selected.length(); i++)
        if (beforePaste.find(selected[i]) >= 0) return;
    pasteUntil = 0;
    array<PiecePose> copies(selected.length());
    for (uint i = 0; i < selected.length(); i++)
    {
        PiecePose source;
        if (!ReadPiecePose(selected[i], copies[i]) ||
            !ReadPiecePose(pasteSource[i], source) || !SamePrefabPose(pastePoses[i], source, 0, 0, 0)) return;
    }
    // A rotated, non-uniformly scaled group can drift on native paste.
    // Confirm every member's class and proximity before repairing it.
    array<bool> matched(copies.length());
    for (uint i = 0; i < copies.length(); i++)
    {
        bool found = false;
        for (uint j = 0; j < copies.length(); j++)
        {
            if (matched[j] || copies[i].kind != pastePoses[j].kind ||
                Math::abs(copies[i].x - pastePoses[j].x) > 150 ||
                Math::abs(copies[i].y - pastePoses[j].y) > 150 ||
                Math::abs(copies[i].z - pastePoses[j].z) > 150) continue;
            matched[j] = found = true;
            break;
        }
        if (!found) return;
    }
    double left = 1e12, right = -1e12;
    for (uint i = 0; i < selected.length(); i++)
    {
        BoxPieceBounds bounds(selected[i]);
        double radius = 0;
        for (uint axis = 0; axis < 3; axis++)
            radius += Math::abs(bounds.worldAxes[axis * 3 + 1]) * bounds.halfSize[axis];
        if (radius <= 0)
        {
            // Older pieces can lack catalog bounds.
            bounds.y = copies[i].y;
            double longest = Math::abs(copies[i].sx);
            if (Math::abs(copies[i].sy) > longest) longest = Math::abs(copies[i].sy);
            if (Math::abs(copies[i].sz) > longest) longest = Math::abs(copies[i].sz);
            radius = 500 * longest;
        }
        if (bounds.y - radius < left) left = bounds.y - radius;
        if (bounds.y + radius > right) right = bounds.y + radius;
    }
    double spacing = pasteOffset + right - left + 100;
    pasteOriginal = selected;
    pasteShift = spacing;
    pasteFile = NewCreatorPrefabName(temporaryCreatorPrefix);
    pastePhase = 1;
}
