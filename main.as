UI::Window@ kit, minimizedKit;
UI::FooterButton@ openKit;
UI::Button@ closeKit, minimizeKit, restoreKit, inspectorTab, notesTab, prefabTab;
int inspectorPage, notesPage, prefabPage, currentPage;
int lastKitMap = -1;
float kitWidth, kitHeight;
bool kitOpen, kitMinimized;
bool cleanTemporaryMaterials = true;

UI::Text@ KitText(const string &in text, int size = 15)
{
    UI::Text@ label = kit.AddText(text, size);
    label.SetWidth(458);
    label.SetWrap(true);
    kit.NewRow();
    return label;
}

void Main()
{
    BuildCreatorToolsInfo();
    @openKit = UI::AddFooterButton("creator tools");
    @kit = UI::CreateWindow();
    kit.SetAnchor(.97f, .16f);
    kit.SetPivot(1.f, 0.f);
    kit.SetBlocksClicks(true);
    kit.SetPadding(14, 12);
    kit.SetRowGap(8);
    kit.SetCornerRadius(12);
    kit.SetBackground(.014f, .021f, .030f, .97f);
    kit.StartHeader();
    kit.AddText("ShotFlix Creator Tools", 24);
    kit.AddSpace(0);
    @minimizeKit = kit.AddButton("Minimize");
    @closeKit = kit.AddButton("Close");
    kit.NewRow();
    @inspectorTab = kit.AddButton("Build Inspector");
    @notesTab = kit.AddButton("Track Notes");
    @prefabTab = kit.AddButton("Prefabs");
    @boxSelectButton = kit.AddIconButton(Plugins::Folder() + "box-select.png");
    boxSelectButton.SetSize(36, 30);
    boxSelectButton.SetTooltip("Box Select");
    kit.NewRow();
    BuildBoxSelectHeader();

    inspectorPage = kit.StartView();
    kit.SetScrolling(inspectorPage, true);
    kit.SetCardStyle(kit.StartCard(false), 0, 0, 0, 0, 0, 0);
    BuildInspectorPage();
    kit.EndCard();
    notesPage = kit.StartView();
    kit.SetScrolling(notesPage, true);
    // Give gaps between the widgets a hit target inside the scroll box.
    kit.SetCardStyle(kit.StartCard(false), 0, 0, 0, 0, 0, 0);
    BuildNotesPage();
    kit.EndCard();
    prefabPage = kit.StartView();
    kit.SetScrolling(prefabPage, true);
    kit.SetCardStyle(kit.StartCard(false), 0, 0, 0, 0, 0, 0);
    BuildPrefabPage();
    kit.EndCard();
    boxSelectPage = kit.StartView();
    kit.SetScrolling(boxSelectPage, true);
    kit.SetCardStyle(kit.StartCard(false), 0, 0, 0, 0, 0, 0);
    BuildBoxSelectPage();
    kit.EndCard();
    ShowKitPage(inspectorPage);
    kit.visible = false;

    @minimizedKit = UI::CreateWindow();
    minimizedKit.SetBlocksClicks(true);
    minimizedKit.SetPadding(4, 4);
    minimizedKit.SetCornerRadius(8);
    minimizedKit.SetBackground(.014f, .021f, .030f, .97f);
    @restoreKit = minimizedKit.AddButton("+");
    restoreKit.SetSize(38, 38);
    restoreKit.SetTooltip("Restore ShotFlix Creator Tools");
    minimizedKit.visible = false;
}

void ShowKitPage(int page)
{
    if (currentPage == boxSelectPage && page != boxSelectPage) ReleaseBoxSelectView();
    currentPage = page;
    boxSelectStart.visible = page == boxSelectPage;
    boxSelectClearFilters.visible = page == boxSelectPage;
    boxSelectStatus.visible = page == boxSelectPage && boxSelectStatus.text != "";
    kit.ShowView(page);
}

bool CanEditPrefabs(bool editing)
{
    return editing && Together::NetMode() == "standalone";
}

void Update(float dt)
{
    UpdateCreatorToolsInfo();
    bool editing = Editor::IsOpen() && !Editor::IsTesting();
    if (cleanTemporaryMaterials && CanEditPrefabs(editing))
    {
        cleanTemporaryMaterials = false;
        CleanupTemporaryCreatorPrefabs();
    }
    bool onTrack = Race::OnTrack();
    int map = Host::MapNumber();
    if (map != lastKitMap)
    {
        lastKitMap = map;
        ResetBoxSelect();
        ResetPrefabPage();
        placedCreatorPrefabs.resize(0);
        ResetLooseReplacement();
        if (editing && currentPage == prefabPage) RefreshCreatorPrefabs();
    }
    if (looseReplacementActive)
    {
        if (CanEditPrefabs(editing)) UpdateLooseReplacement();
        return;
    }
    if (boxSelectActive)
    {
        UpdateBoxSelectDrag(editing);
        return;
    }
    bool footerClicked = openKit.Clicked();
    if (kitMinimized && (restoreKit.Clicked() || footerClicked))
        kitMinimized = false;
    else if (footerClicked)
    {
        kitOpen = !kitOpen && (editing || onTrack);
        if (kitOpen)
        {
            if (editing)
            {
                if (currentPage == prefabPage) RefreshCreatorPrefabs(SelectedCreatorPrefab());
                ShowKitPage(currentPage);
            }
            else
                ShowKitPage(notesPage);
        }
    }
    if (kitOpen && !kitMinimized && minimizeKit.Clicked())
        kitMinimized = true;
    if (closeKit.Clicked() || (!editing && !onTrack))
    {
        kitOpen = false;
        kitMinimized = false;
    }

    if (!editing || !kitOpen || kitMinimized) ReleaseBoxSelectView();
    if (!kitOpen || !editing)
        ResetInspector();
    bool showKit = kitOpen && !kitMinimized;
    bool showRestore = kitOpen && kitMinimized;
    if (kit.visible != showKit) kit.visible = showKit;
    if (minimizedKit.visible != showRestore) minimizedKit.visible = showRestore;
    if (!kitOpen)
        return;

    float width, height;
    if (UI::ScreenSize(width, height) && (width != kitWidth || height != kitHeight))
    {
        kitWidth = width;
        kitHeight = height;
        kit.SetRect(width * .64f, height * .13f, width * .34f, height * .68f);
        minimizedKit.SetRect(width * .98f - 46, height * .13f, 46, 46);
    }

    if (kitMinimized)
    {
        if (scanActive) UpdateInspector(editing);
        return;
    }

    if (inspectorTab.Clicked()) ShowKitPage(inspectorPage);
    if (notesTab.Clicked()) ShowKitPage(notesPage);
    boxSelectButton.visible = CanEditPrefabs(editing);
    if (boxSelectButton.visible && boxSelectButton.Clicked())
    {
        if (boxSelectSampleClass == "") ReadBoxSample();
        ShowKitPage(boxSelectPage);
    }
    prefabTab.visible = editing;
    if (prefabTab.Clicked() && editing)
    {
        if (currentPage != prefabPage)
        {
            ResetPrefabPage();
            RefreshCreatorPrefabs();
        }
        ShowKitPage(prefabPage);
    }

    if (currentPage == prefabPage)
        UpdatePrefabPage(editing);
    if (currentPage == inspectorPage || scanActive)
        UpdateInspector(editing);
    if (currentPage == notesPage)
        UpdateNotes(editing);
    if (currentPage == boxSelectPage && CanEditPrefabs(editing))
    {
        UpdateBoxSelectPage(dt);
        boxSelectStatus.visible = boxSelectStatus.text != "";
    }
}
