const uint maxDeconstructSelection = 128;
const string materialPrefabPrefix = "ShotFlix_CreatorTools_";
const string temporaryMaterialPrefix = "ShotFlix_CTTemp_";
UI::Dropdown@ materialPrefabList;
UI::TextInput@ materialPrefabName, selectionPrefabName;
UI::Text@ materialPrefabInfo, materialPrefabStatus;
UI::Button@ beginSelectionSave, confirmSelectionSave, cancelSelectionSave;
UI::Button@ placeCreatorPrefab, renameCreatorPrefab, deleteCreatorPrefab;
UI::Button@ confirmCreatorPrefabDelete, cancelCreatorPrefabDelete;
UI::Button@ copyPlacedCreatorPrefab, deconstructCreatorPrefab;
class PlacedCreatorPrefab
{
    array<int> pieces;
}
array<PlacedCreatorPrefab> placedCreatorPrefabs;
array<string> materialPrefabs;
string pendingCreatorPrefabDelete;
bool namingSelectionPrefab;

void BuildPrefabPage()
{
    @beginSelectionSave = kit.AddButton("Save selection");
    beginSelectionSave.SetTooltip("Save two or more selected pieces with their current finishes.");
    kit.NewRow();
    @selectionPrefabName = kit.AddTextInput(458, "Prefab name (optional)", 15);
    selectionPrefabName.clearOnSubmit = false;
    kit.NewRow();
    @confirmSelectionSave = kit.AddButton("Save prefab");
    @cancelSelectionSave = kit.AddButton("Cancel save");
    kit.NewRow();
    KitText("Saved prefabs", 18);
    @materialPrefabList = kit.AddDropdown(458);
    kit.NewRow();
    @materialPrefabInfo = KitText("");
    @placeCreatorPrefab = kit.AddButton("Place prefab");
    kit.NewRow();
    @materialPrefabName = kit.AddTextInput(458, "New prefab name", 15);
    materialPrefabName.clearOnSubmit = false;
    kit.NewRow();
    @renameCreatorPrefab = kit.AddButton("Rename prefab");
    @deleteCreatorPrefab = kit.AddButton("Delete prefab");
    @confirmCreatorPrefabDelete = kit.AddButton("Confirm delete prefab");
    @cancelCreatorPrefabDelete = kit.AddButton("Cancel delete");
    kit.NewRow();
    @materialPrefabStatus = KitText("", 14);
    @copyPlacedCreatorPrefab = kit.AddButton("Copy placed prefab");
    copyPlacedCreatorPrefab.SetTooltip("Place a copy with the selected prefab's current layout and finishes.");
    @deconstructCreatorPrefab = kit.AddButton("Deconstruct prefab");
    deconstructCreatorPrefab.SetTooltip("Keep every piece in place and make it independently editable.");
    kit.NewRow();
    ResetPrefabPage();
}

string SelectedCreatorPrefab()
{
    int index = materialPrefabList.selected - 1;
    return index < 0 || uint(index) >= materialPrefabs.length() ? "" : materialPrefabs[index];
}

string CreatorPrefabLabel(const string &in file)
{
    string name;
    for (uint i = materialPrefabPrefix.length(); i < file.length(); i++)
        name += file[i] == 95 ? " " : file.substr(i, 1);
    return name;
}

void ShowCreatorPrefab()
{
    string file = SelectedCreatorPrefab();
    materialPrefabName.value = file == "" ? "" : CreatorPrefabLabel(file);
    int pieces = file == "" ? -1 : Json::Count(Prefabs::Read(file), "items");
    materialPrefabInfo.text = pieces > 0 ? "" + pieces + " pieces" : "";
}

void RefreshCreatorPrefabs(const string &in selected = "")
{
    array<string>@ files = Prefabs::List();
    materialPrefabs.resize(0);
    for (uint i = 0; i < files.length(); i++)
        if (files[i].findFirst(materialPrefabPrefix) == 0) materialPrefabs.insertLast(files[i]);
    materialPrefabList.ClearOptions();
    materialPrefabList.AddOption(materialPrefabs.isEmpty() ? "No saved prefabs" : "Choose a saved prefab");
    for (uint i = 0; i < materialPrefabs.length(); i++)
        materialPrefabList.AddOption(CreatorPrefabLabel(materialPrefabs[i]));
    materialPrefabList.selected = materialPrefabs.find(selected) + 1;
    ShowCreatorPrefab();
}

void ResetPrefabPage()
{
    pendingCreatorPrefabDelete = "";
    namingSelectionPrefab = false;
    selectionPrefabName.value = "";
    selectionPrefabName.visible = false;
    confirmSelectionSave.visible = false;
    cancelSelectionSave.visible = false;
    materialPrefabStatus.text = "";
    materialPrefabInfo.text = "";
    materialPrefabName.value = "";
    materialPrefabList.selected = 0;
    copyPlacedCreatorPrefab.visible = false;
    deconstructCreatorPrefab.visible = false;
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

void CopyPlacedCreatorPrefab(const array<int> &in selection)
{
    array<PrefabPiece> sourcePoses, copyPoses;
    if (!IsSinglePrefabGroup(selection) || !ReadPrefabPieces(selection, sourcePoses))
    {
        materialPrefabStatus.text = "Select one placed prefab made of supported pieces to copy it.";
        return;
    }
    string file = NewCreatorPrefabName(temporaryMaterialPrefix), reply;
    string original = ReadPlacedSnapshot(file, selection.length());
    if (original == "")
    {
        DeleteTemporaryPrefab(file);
        materialPrefabStatus.text = "Ballest could not read the selected prefab.";
        return;
    }
    array<int>@ copies = Prefabs::Spawn(file, reply);
    string copied = copies.length() == selection.length() ? ReadPlacedSnapshot(file, copies.length()) : "";
    bool verified = SamePrefabItemStates(original, copied);
    if (verified && ReadPrefabPieces(copies, copyPoses))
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
    DeleteTemporaryPrefab(file);
    materialPrefabStatus.text = verified ? "Copied " + copies.length() + " pieces with their current finishes." :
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
    string newFile = materialPrefabPrefix + name;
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
    return "Enter 1-" + (64 - materialPrefabPrefix.length()) + " characters. Use letters, numbers, spaces, hyphens, or underscores.";
}

string NewCreatorPrefabName(const string &in prefix = materialPrefabPrefix)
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
    materialPrefabStatus.text = "Select 2 to 4,096 pieces to save a prefab.";
    return false;
}

void SaveSelectionPrefab(const string &in label)
{
    if (!ValidatePrefabSelection()) return;
    string reason, reply;
    string file = CreatorPrefabSaveFilename(label, reason);
    if (file == "")
    {
        materialPrefabStatus.text = reason;
        return;
    }
    if (!Prefabs::Save(file, false, reply))
    {
        materialPrefabStatus.text = "Couldn't save this selection as a prefab.";
        Log::Info(reply);
        return;
    }
    namingSelectionPrefab = false;
    selectionPrefabName.value = "";
    RefreshCreatorPrefabs(file);
    materialPrefabStatus.text = "Saved prefab: " + CreatorPrefabLabel(file) + ".";
}

void RenameSavedCreatorPrefab(const string &in oldFile, const string &in label)
{
    string newFile = CreatorPrefabFilename(label);
    if (newFile == "")
    {
        materialPrefabStatus.text = CreatorPrefabNameHelp();
        return;
    }
    if (newFile == oldFile) return;
    if (CreatorPrefabNameTaken(newFile))
    {
        materialPrefabStatus.text = "That prefab name is already in use.";
        return;
    }
    string data = Prefabs::Read(oldFile);
    if (data == "")
    {
        RefreshCreatorPrefabs();
        materialPrefabStatus.text = "That prefab could not be read.";
        return;
    }
    string result = Prefabs::Write(newFile, data);
    if (result != "" || Prefabs::Read(newFile) != data)
    {
        RefreshCreatorPrefabs(oldFile);
        materialPrefabStatus.text = "Couldn't verify the renamed file. The original prefab is still saved.";
        if (result != "") Log::Info(result);
        return;
    }
    string reply;
    bool removed = Prefabs::Delete(oldFile, reply);
    RefreshCreatorPrefabs(newFile);
    materialPrefabStatus.text = removed ? "Renamed to " + CreatorPrefabLabel(newFile) + "." :
        "Saved as " + CreatorPrefabLabel(newFile) + ". The old file could not be removed.";
    if (!removed) Log::Info(reply);
}

void UpdatePrefabPage(bool editing)
{
    if (materialPrefabList.Changed())
    {
        pendingCreatorPrefabDelete = "";
        materialPrefabStatus.text = "";
        ShowCreatorPrefab();
    }
    string file = SelectedCreatorPrefab();
    bool confirming = pendingCreatorPrefabDelete != "";
    bool hasFile = editing && file != "";
    bool canManage = hasFile && !confirming && !namingSelectionPrefab;
    placeCreatorPrefab.visible = canManage;
    materialPrefabName.visible = canManage;
    renameCreatorPrefab.visible = canManage;
    deleteCreatorPrefab.visible = canManage;
    confirmCreatorPrefabDelete.visible = hasFile && confirming;
    cancelCreatorPrefabDelete.visible = hasFile && confirming;
    beginSelectionSave.visible = editing && !confirming && !namingSelectionPrefab;
    selectionPrefabName.visible = editing && namingSelectionPrefab;
    confirmSelectionSave.visible = selectionPrefabName.visible;
    cancelSelectionSave.visible = selectionPrefabName.visible;
    array<int>@ selection = Editor::Selection();
    bool canUsePlaced = CanEditPrefabs(editing) && !confirming && !namingSelectionPrefab;
    int selectedPlaced = canUsePlaced ? SelectedPlacedCreatorPrefab(selection) : -1;
    copyPlacedCreatorPrefab.visible = canUsePlaced && selection.length() >= 2 && selection.length() <= 4096;
    deconstructCreatorPrefab.visible = selectedPlaced >= 0 && selection.length() <= maxDeconstructSelection;
    if (copyPlacedCreatorPrefab.visible && copyPlacedCreatorPrefab.Clicked())
    {
        CopyPlacedCreatorPrefab(selection);
        return;
    }
    if (deconstructCreatorPrefab.visible && deconstructCreatorPrefab.Clicked())
    {
        BeginDeconstruction(selection);
        return;
    }
    if (editing && beginSelectionSave.Clicked())
    {
        if (ValidatePrefabSelection())
        {
            namingSelectionPrefab = true;
            materialPrefabStatus.text = "";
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
            materialPrefabStatus.text = "";
        }
        else if (confirmSelectionSave.Clicked() || submitted)
            SaveSelectionPrefab(submitted ? selectionPrefabName.text : selectionPrefabName.typed);
        return;
    }
    if (!hasFile) return;
    if (cancelCreatorPrefabDelete.Clicked())
    {
        pendingCreatorPrefabDelete = "";
        materialPrefabStatus.text = "";
        return;
    }
    if (confirmCreatorPrefabDelete.Clicked() && pendingCreatorPrefabDelete == file)
    {
        pendingCreatorPrefabDelete = "";
        string reply;
        bool removed = Prefabs::Delete(file, reply);
        RefreshCreatorPrefabs(removed ? "" : file);
        materialPrefabStatus.text = removed ? "Deleted " + CreatorPrefabLabel(file) + "." : "Couldn't delete the prefab file.";
        if (!removed) Log::Info(reply);
        return;
    }
    if (confirming) return;
    if (deleteCreatorPrefab.Clicked())
    {
        pendingCreatorPrefabDelete = file;
        materialPrefabStatus.text = "Permanently delete the saved prefab '" + CreatorPrefabLabel(file) + "'?";
        return;
    }
    bool submitted = materialPrefabName.Submitted();
    if (renameCreatorPrefab.Clicked() || submitted)
        RenameSavedCreatorPrefab(file, submitted ? materialPrefabName.text : materialPrefabName.typed);
    if (placeCreatorPrefab.Clicked())
    {
        string reply;
        array<int>@ pieces = Prefabs::Spawn(file, reply);
        if (!pieces.isEmpty()) RememberPlacedCreatorPrefab(pieces);
        materialPrefabStatus.text = pieces.isEmpty() ? "Couldn't place the saved prefab." :
            "Placed " + CreatorPrefabLabel(file) + " in front of the camera.";
        if (pieces.isEmpty()) Log::Info(reply);
    }
}
