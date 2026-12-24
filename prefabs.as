UI::Button@ returnDeconstructedPrefab;
array<int> lastDeconstructedPieces;
bool prefabListLoaded;
string lastDeconstructedName;
int deconstructedMap = -1;

void RememberDeconstruction(const array<int> &in pieces, const string &in group)
{
    lastDeconstructedPieces = pieces;
    lastDeconstructedName = group == "" ? "RestoredPrefab" : group;
    deconstructedMap = Host::MapNumber();
}

bool CanReturnDeconstructedPrefab(const array<int> &in selection)
{
    if (deconstructedMap != Host::MapNumber() || lastDeconstructedPieces.isEmpty()) return false;
    for (uint i = 0; i < selection.length(); i++)
        if (lastDeconstructedPieces.find(selection[i]) < 0) return false;
    for (uint i = 0; i < lastDeconstructedPieces.length(); i++)
        if (Editor::PieceClass(lastDeconstructedPieces[i]) == "") return false;
    return true;
}

void ReturnDeconstructedPrefab(const array<int> &in selection)
{
    Editor::Select(lastDeconstructedPieces);
    if (!SamePieceSelection(lastDeconstructedPieces, Editor::Selection()))
    {
        Editor::Select(selection);
        prefabStatus.text = "Some pieces are grouped with other assets. Select the original pieces before regrouping.";
        return;
    }
    if (!Editor::GroupSelection(lastDeconstructedName))
    {
        Editor::Select(selection);
        prefabStatus.text = "Ballest could not regroup the deconstructed pieces.";
        return;
    }
    RememberPlacedCreatorPrefab(lastDeconstructedPieces);
    lastDeconstructedPieces.resize(0);
    prefabStatus.text = "Returned the prefab to solid state.";
}

const uint maxDeconstructPieces = 128;
const string creatorPrefabPrefix = "ShotFlix_CreatorTools_";
const string temporaryCreatorPrefix = "ShotFlix_CTTemp_";
UI::Dropdown@ prefabList;
UI::TextInput@ prefabName, selectionPrefabName;
UI::Text@ prefabInfo, prefabStatus, prefabLocalOnly, prefabLibraryTitle;
UI::Button@ beginSelectionSave, confirmSelectionSave, cancelSelectionSave;
UI::Button@ placePrefab, renamePrefab, deletePrefab;
UI::Button@ confirmPrefabDelete, cancelPrefabDelete;
UI::Button@ copyPlacedPrefab, deconstructPrefab;
class PlacedCreatorPrefab
{
    array<int> pieces;
}
array<PlacedCreatorPrefab> placedCreatorPrefabs;
array<string> creatorPrefabs;
string pendingPrefabDelete;
bool namingSelectionPrefab;

void BuildPrefabPage()
{
    @prefabLocalOnly = KitText("Prefabs are available on local maps only.");
    prefabLocalOnly.visible = false;
    @beginSelectionSave = kit.AddButton("Save selection");
    beginSelectionSave.SetTooltip("Save two or more selected pieces with their current finishes.");
    kit.NewRow();
    @selectionPrefabName = kit.AddTextInput(458, "Prefab name (optional)", 15);
    selectionPrefabName.clearOnSubmit = false;
    kit.NewRow();
    @confirmSelectionSave = kit.AddButton("Save prefab");
    @cancelSelectionSave = kit.AddButton("Cancel save");
    kit.NewRow();
    @prefabLibraryTitle = KitText("Saved prefabs", 18);
    @prefabList = kit.AddDropdown(458);
    kit.NewRow();
    @prefabInfo = KitText("");
    @placePrefab = kit.AddButton("Place prefab");
    kit.NewRow();
    @prefabName = kit.AddTextInput(458, "New prefab name", 15);
    prefabName.clearOnSubmit = false;
    kit.NewRow();
    @renamePrefab = kit.AddButton("Rename prefab");
    @deletePrefab = kit.AddButton("Delete prefab");
    @confirmPrefabDelete = kit.AddButton("Confirm delete prefab");
    @cancelPrefabDelete = kit.AddButton("Cancel delete");
    kit.NewRow();
    @prefabStatus = KitText("", 14);
    @copyPlacedPrefab = kit.AddButton("Copy placed prefab");
    copyPlacedPrefab.SetTooltip("Place a copy with the selected prefab's current layout and finishes.");
    @deconstructPrefab = kit.AddButton("Deconstruct prefab");
    kit.NewRow();
    @returnDeconstructedPrefab = kit.AddButton("Return Deconstruct to Solid State");
    returnDeconstructedPrefab.SetTooltip("Group the pieces from the most recent deconstruction in their current positions.");
    returnDeconstructedPrefab.visible = false;
    deconstructPrefab.SetTooltip("Keep every piece in place and make it independently editable.");
    kit.NewRow();
    ResetPrefabPage();
}

string SelectedCreatorPrefab()
{
    int index = prefabList.selected - 1;
    return index < 0 || uint(index) >= creatorPrefabs.length() ? "" : creatorPrefabs[index];
}

string CreatorPrefabLabel(const string &in file)
{
    string name;
    for (uint i = creatorPrefabPrefix.length(); i < file.length(); i++)
        name += file[i] == 95 ? " " : file.substr(i, 1);
    return name;
}

void ShowCreatorPrefab()
{
    string file = SelectedCreatorPrefab();
    prefabName.value = file == "" ? "" : CreatorPrefabLabel(file);
    int pieces = file == "" ? -1 : Json::Count(Prefabs::Read(file), "items");
    prefabInfo.text = pieces > 0 ? "" + pieces + " pieces" : "";
}

void RefreshCreatorPrefabs(const string &in selected = "")
{
    array<string>@ files = Prefabs::List();
    array<string> saved;
    for (uint i = 0; i < files.length(); i++)
        if (files[i].findFirst(creatorPrefabPrefix) == 0) saved.insertLast(files[i]);
    int index = saved.find(selected) + 1;
    if (prefabListLoaded && saved == creatorPrefabs && prefabList.selected == index) return;
    bool listChanged = !prefabListLoaded || saved != creatorPrefabs;
    prefabListLoaded = true;
    if (listChanged)
    {
        creatorPrefabs = saved;
        prefabList.ClearOptions();
        prefabList.AddOption(creatorPrefabs.isEmpty() ? "No saved prefabs" : "Choose a saved prefab");
        for (uint i = 0; i < creatorPrefabs.length(); i++)
            prefabList.AddOption(CreatorPrefabLabel(creatorPrefabs[i]));
    }
    if (prefabList.selected != index) prefabList.selected = index;
    ShowCreatorPrefab();
}

void ResetPrefabPage()
{
    pendingPrefabDelete = "";
    namingSelectionPrefab = false;
    selectionPrefabName.value = "";
    selectionPrefabName.visible = false;
    confirmSelectionSave.visible = false;
    cancelSelectionSave.visible = false;
    prefabStatus.text = "";
    prefabInfo.text = "";
    prefabName.value = "";
    prefabList.selected = 0;
    copyPlacedPrefab.visible = false;
    deconstructPrefab.visible = false;
    returnDeconstructedPrefab.visible = false;
}

void RememberPlacedCreatorPrefab(const array<int> &in pieces)
{
    PlacedCreatorPrefab placed;
    placed.pieces = pieces;
    placedCreatorPrefabs.insertLast(placed);
}

int SelectedPlacedCreatorPrefab(const array<int> &in selection)
{
    if (selection.length() < 2) return -1;
    for (uint i = 0; i < placedCreatorPrefabs.length(); i++)
        if (SamePieceSelection(selection, placedCreatorPrefabs[i].pieces)) return int(i);
    return -1;
}

bool ReadPrefabCopyPoses(const array<int> &in ids, array<PiecePose> &out poses)
{
    poses.resize(ids.length());
    for (uint i = 0; i < ids.length(); i++)
    {
        if (!ReadPiecePose(ids[i], poses[i])) return false;
        string kind = poses[i].kind;
        if (!CanRecreatePrefabClass(kind) && (kind != "BP_Spline_C" || Editor::CurveData(ids[i]) == ""))
            return false;
    }
    return true;
}
 
void CopyPlacedCreatorPrefab(const array<int> &in selection)
{
    array<PiecePose> sourcePoses, copyPoses;
    if (!IsSinglePrefabGroup(selection) || !ReadPrefabCopyPoses(selection, sourcePoses))
    {
        prefabStatus.text = "Select one placed prefab made of supported pieces to copy it.";
        return;
    }
    string file = NewCreatorPrefabName(temporaryCreatorPrefix), reply;
    string original = ReadPlacedSnapshot(file, selection.length());
    if (original == "")
    {
        FinishTemporaryPrefab(file, "");
        prefabStatus.text = "Ballest could not read the selected prefab.";
        return;
    }
    array<int>@ copies = Prefabs::Spawn(file, reply);
    string copied = copies.length() == selection.length() ? ReadPlacedSnapshot(file, copies.length()) : "";
    bool verified = SamePrefabItemStates(original, copied);
    if (verified && ReadPrefabCopyPoses(copies, copyPoses))
    {
        double x = 0, y = 0, z = 0;
        for (uint i = 0; i < sourcePoses.length(); i++)
        {
            x += sourcePoses[i].x - copyPoses[i].x;
            y += sourcePoses[i].y - copyPoses[i].y;
            z += sourcePoses[i].z - copyPoses[i].z;
        }
        double count = sourcePoses.length();
        verified = SamePrefabLayout(sourcePoses, copyPoses, x / count, y / count, z / count);
    }
    else verified = false;
    if (verified) RememberPlacedCreatorPrefab(copies);
    else
    {
        if (!copies.isEmpty()) DeletePrefabPieces(copies);
        Editor::Select(selection);
    }
    FinishTemporaryPrefab(file, "");
    prefabStatus.text = verified ? "Copied " + copies.length() + " pieces with their current finishes." :
        "Could not verify the copied layout and finishes. The original prefab remains in place.";
}

bool SamePrefabFilename(const string &in a, const string &in b)
{
    if (a.length() != b.length()) return false;
    for (uint i = 0; i < a.length(); i++)
    {
        uint8 left = a[i], right = b[i];
        if (left >= 65 && left <= 90) left += 32;
        if (right >= 65 && right <= 90) right += 32;
        if (left != right) return false;
    }
    return true;
}

string CreatorPrefabFilename(const string &in label)
{
    string name;
    bool space = false;
    for (uint i = 0; i < label.length(); i++)
    {
        if (label[i] == 32) { space = !name.isEmpty(); continue; }
        if (space) name += "_";
        name += label.substr(i, 1);
        space = false;
    }
    string newFile = creatorPrefabPrefix + name;
    return name.isEmpty() || !Prefabs::ValidName(newFile) ? "" : newFile;
}

bool CreatorPrefabNameTaken(const string &in file)
{
    array<string>@ names = Prefabs::List();
    for (uint i = 0; i < names.length(); i++)
        if (SamePrefabFilename(names[i], file)) return true;
    return false;
}

string CreatorPrefabNameHelp()
{
    return "Enter 1-" + (64 - creatorPrefabPrefix.length()) + " characters. Use letters, numbers, spaces, hyphens, or underscores.";
}

string NewCreatorPrefabName(const string &in prefix = creatorPrefabPrefix)
{
    array<string>@ existing = Prefabs::List();
    string stem = prefix + uint64(Host::Time() * 1000.0);
    string name = stem;
    for (uint i = 1; existing.find(name) >= 0; i++)
        name = stem + "_" + i;
    return name;
}

string CreatorPrefabSaveFilename(const string &in label, string &out reason)
{
    reason = "";
    if (label == "") return NewCreatorPrefabName();
    string file = CreatorPrefabFilename(label);
    if (file == "") reason = CreatorPrefabNameHelp();
    else if (CreatorPrefabNameTaken(file)) reason = "That prefab name is already in use.";
    return reason == "" ? file : "";
}

bool ValidatePrefabSelection()
{
    uint count = Editor::Selection().length();
    if (count >= 2 && count <= 4096) return true;
    prefabStatus.text = "Select 2 to 4,096 pieces to save a prefab.";
    return false;
}

void SaveSelectionPrefab(const string &in label)
{
    if (!ValidatePrefabSelection()) return;
    string reason, reply;
    string file = CreatorPrefabSaveFilename(label, reason);
    if (file == "")
    {
        prefabStatus.text = reason;
        return;
    }
    if (!Prefabs::Save(file, false, reply))
    {
        prefabStatus.text = "Couldn't save this selection as a prefab.";
        Log::Info(reply);
        return;
    }
    namingSelectionPrefab = false;
    selectionPrefabName.value = "";
    RefreshCreatorPrefabs(file);
    prefabStatus.text = "Saved prefab: " + CreatorPrefabLabel(file) + ".";
}

void RenameSavedCreatorPrefab(const string &in oldFile, const string &in label)
{
    string newFile = CreatorPrefabFilename(label);
    if (newFile == "")
    {
        prefabStatus.text = CreatorPrefabNameHelp();
        return;
    }
    if (newFile == oldFile) return;
    if (CreatorPrefabNameTaken(newFile))
    {
        prefabStatus.text = "That prefab name is already in use.";
        return;
    }
    string data = Prefabs::Read(oldFile);
    if (data == "")
    {
        RefreshCreatorPrefabs();
        prefabStatus.text = "That prefab could not be read.";
        return;
    }
    string result = Prefabs::Write(newFile, data);
    if (result != "" || Prefabs::Read(newFile) != data)
    {
        RefreshCreatorPrefabs(oldFile);
        prefabStatus.text = "Couldn't verify the renamed file. The original prefab is still saved.";
        if (result != "") Log::Info(result);
        return;
    }
    string reply;
    bool removed = Prefabs::Delete(oldFile, reply);
    RefreshCreatorPrefabs(newFile);
    prefabStatus.text = removed ? "Renamed to " + CreatorPrefabLabel(newFile) + "." :
        "Saved as " + CreatorPrefabLabel(newFile) + ". The old file could not be removed.";
    if (!removed) Log::Info(reply);
}

void UpdatePrefabPage(bool editing)
{
    bool local = CanEditPrefabs(editing);
    prefabLocalOnly.visible = editing && !local;
    prefabLibraryTitle.visible = local;
    prefabList.visible = local;
    prefabInfo.visible = local;
    prefabStatus.visible = local;
    if (!local)
    {
        ResetPrefabPage();
        placePrefab.visible = false;
        prefabName.visible = false;
        renamePrefab.visible = false;
        deletePrefab.visible = false;
        confirmPrefabDelete.visible = false;
        cancelPrefabDelete.visible = false;
        beginSelectionSave.visible = false;
        return;
    }

    if (prefabList.Changed())
    {
        pendingPrefabDelete = "";
        prefabStatus.text = "";
        ShowCreatorPrefab();
    }
    string file = SelectedCreatorPrefab();
    bool confirming = pendingPrefabDelete != "";
    bool hasFile = editing && file != "";
    bool canManage = hasFile && !confirming && !namingSelectionPrefab;
    placePrefab.visible = canManage;
    prefabName.visible = canManage;
    renamePrefab.visible = canManage;
    deletePrefab.visible = canManage;
    confirmPrefabDelete.visible = hasFile && confirming;
    cancelPrefabDelete.visible = hasFile && confirming;
    beginSelectionSave.visible = editing && !confirming && !namingSelectionPrefab;
    selectionPrefabName.visible = editing && namingSelectionPrefab;
    confirmSelectionSave.visible = selectionPrefabName.visible;
    cancelSelectionSave.visible = selectionPrefabName.visible;
    array<int>@ selection = Editor::Selection();
    bool canUsePlaced = CanEditPrefabs(editing) && !confirming && !namingSelectionPrefab;
    int selectedPlaced = canUsePlaced ? SelectedPlacedCreatorPrefab(selection) : -1;
    copyPlacedPrefab.visible = canUsePlaced && selection.length() >= 2 && selection.length() <= 4096;
    deconstructPrefab.visible = selectedPlaced >= 0 && selection.length() <= maxDeconstructPieces &&
                                interruptedDeconstructionMap < 0;
    bool canReturn = canUsePlaced && CanReturnDeconstructedPrefab(selection);
    if (returnDeconstructedPrefab.visible != canReturn) returnDeconstructedPrefab.visible = canReturn;
    if (canReturn && returnDeconstructedPrefab.Clicked())
    {
        ReturnDeconstructedPrefab(selection);
        return;
    }
    if (copyPlacedPrefab.visible && copyPlacedPrefab.Clicked())
    {
        CopyPlacedCreatorPrefab(selection);
        return;
    }
    if (deconstructPrefab.visible && deconstructPrefab.Clicked())
    {
        if (BeginDeconstruction(selection)) deconstructPrefab.visible = false;
        return;
    }
    if (editing && beginSelectionSave.Clicked())
    {
        if (ValidatePrefabSelection())
        {
            namingSelectionPrefab = true;
            prefabStatus.text = "";
        }
        return;
    }
    if (editing && namingSelectionPrefab)
    {
        bool submitted = selectionPrefabName.Submitted();
        if (cancelSelectionSave.Clicked())
        {
            namingSelectionPrefab = false;
            selectionPrefabName.value = "";
            prefabStatus.text = "";
        }
        else if (confirmSelectionSave.Clicked() || submitted)
            SaveSelectionPrefab(submitted ? selectionPrefabName.text : selectionPrefabName.typed);
        return;
    }
    if (!hasFile) return;
    if (cancelPrefabDelete.Clicked())
    {
        pendingPrefabDelete = "";
        prefabStatus.text = "";
        return;
    }
    if (confirmPrefabDelete.Clicked() && pendingPrefabDelete == file)
    {
        pendingPrefabDelete = "";
        string reply;
        bool removed = Prefabs::Delete(file, reply);
        RefreshCreatorPrefabs(removed ? "" : file);
        prefabStatus.text = removed ? "Deleted " + CreatorPrefabLabel(file) + "." : "Couldn't delete the prefab file.";
        if (!removed) Log::Info(reply);
        return;
    }
    if (confirming) return;
    if (deletePrefab.Clicked())
    {
        pendingPrefabDelete = file;
        prefabStatus.text = "Permanently delete the saved prefab '" + CreatorPrefabLabel(file) + "'?";
        return;
    }
    bool submitted = prefabName.Submitted();
    if (renamePrefab.Clicked() || submitted)
        RenameSavedCreatorPrefab(file, submitted ? prefabName.text : prefabName.typed);
    if (placePrefab.Clicked())
    {
        string reply;
        array<int>@ pieces = Prefabs::Spawn(file, reply);
        if (!pieces.isEmpty()) RememberPlacedCreatorPrefab(pieces);
        prefabStatus.text = pieces.isEmpty() ? "Couldn't place the saved prefab." :
            "Placed " + CreatorPrefabLabel(file) + " in front of the camera.";
        if (pieces.isEmpty()) Log::Info(reply);
    }
}
