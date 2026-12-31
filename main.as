UI::Window@ kit, minimizedKit;
UI::FooterButton@ openKit;
UI::Button@ closeKit, minimizeKit, restoreKit, inspectorTab, notesTab, prefabTab;
int inspectorPage, notesPage, prefabPage, currentPage;
int lastKitMap = -1;
float kitWidth, kitHeight;
bool kitOpen, kitMinimized;
bool cleanTemporaryPrefabs = true;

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
    BuildTrackTab();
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
    BuildTrackJoints();
    seamPage = kit.StartView();
    kit.SetScrolling(seamPage, true);
    BuildSeamPage();
    extendPage = kit.StartView();
    kit.SetScrolling(extendPage, true);
    BuildExtendPage();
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
    if (currentPage == boxSelectPage && page != boxSelectPage)
    {
        array<int>@ selection = Editor::Selection();
        if (selection.isEmpty())
            @selection = boxSelectionForTabs;
        ReleaseBoxSelectView();
        if (!selection.isEmpty() && Editor::Selection().isEmpty()) Editor::Select(selection);
    }
    if ((currentPage == seamPage || currentPage == extendPage) && page != currentPage) ClearTrackPlan();
    currentPage = page;
    boxSelectStart.visible = page == boxSelectPage;
    boxSelectClearFilters.visible = page == boxSelectPage;
    boxSelectStatus.visible = page == boxSelectPage && boxSelectStatus.text != "";
    kit.ShowView(page);
}

void OpenCreatorToolsView(bool editing)
{
    if (!editing)
    {
        ShowKitPage(notesPage);
        return;
    }
    if (currentPage == prefabPage && CanEditPrefabs(editing)) RefreshCreatorPrefabs(SelectedCreatorPrefab());
    ShowKitPage(currentPage);
}

bool CanEditPrefabs(bool editing)
{
    return editing && Together::NetMode() == "standalone";
}

void Update(float dt)
{
    UpdateCreatorToolsInfo();
    bool editing = Editor::IsOpen() && !Editor::IsTesting();
    if (cleanTemporaryPrefabs && CanEditPrefabs(editing))
    {
        cleanTemporaryPrefabs = false;
        CleanupTemporaryCreatorPrefabs();
    }
    bool onTrack = Race::OnTrack();
    int map = Host::MapNumber();
    if (map != lastKitMap)
    {
        lastKitMap = map;
        ResetBoxSelect();
        ResetTrackTools();
        ResetPrefabPage();
        placedCreatorPrefabs.resize(0);
        ResetDeconstruction();
        if (CanEditPrefabs(editing) && currentPage == prefabPage) RefreshCreatorPrefabs();
    }
    if ((editing || onTrack) && !Plugins::ManagerShown() && !Editor::Typing() &&
        !Input::Down(Input::Key(16)) && !Input::Down(Input::Key(17)) && !Input::Down(Input::Key(18)) &&
        Input::Pressed(Input::Key(113)))
    {
        if (boxSelectActive) EndBoxSelect("Selection canceled.");
        kitOpen = !kitOpen;
        kitMinimized = false;
        if (kitOpen) OpenCreatorToolsView(editing);
        else
        {
            ReleaseBoxSelectView();
            if (trackPlanMode != 0) ClearTrackPlan();
            ResetInspector();
        }
        if (kit.visible != kitOpen) kit.visible = kitOpen;
        if (minimizedKit.visible) minimizedKit.visible = false;
    }
    RefreshExtensionPieces(CanEditPrefabs(editing));
    UpdateSeamLock(CanEditPrefabs(editing) && !deconstructActive && !boxSelectActive);
    ObserveGroupPaste(CanEditPrefabs(editing) && !deconstructActive && !boxSelectActive);
    if (CanEditPrefabs(editing)) CleanInterruptedDeconstruction();
    if (deconstructActive)
    {
        if (!CanEditPrefabs(editing))
            InterruptDeconstruction();
        else
        {
            UpdateDeconstruction();
            return;
        }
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
        if (kitOpen) OpenCreatorToolsView(editing);
    }
    if (kitOpen && !kitMinimized && minimizeKit.Clicked())
        kitMinimized = true;
    if (closeKit.Clicked() || (!editing && !onTrack))
    {
        kitOpen = false;
        kitMinimized = false;
    }
    if (!editing || !kitOpen || kitMinimized)
    {
        ReleaseBoxSelectView();
        if (trackPlanMode != 0) ClearTrackPlan();
    }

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

    PreserveBoxSelectionForTabs(editing);
    if (inspectorTab.Clicked()) ShowKitPage(inspectorPage);
    if (notesTab.Clicked()) ShowKitPage(notesPage);
    boxSelectButton.visible = CanEditPrefabs(editing);
    if (boxSelectButton.visible && boxSelectButton.Clicked())
    {
        if (boxSelectSampleClass == "") ReadBoxSample();
        ShowKitPage(boxSelectPage);
    }
    trackTab.visible = CanEditPrefabs(editing);
    if (trackTab.visible && trackTab.Clicked()) ShowKitPage(seamPage);
    prefabTab.visible = editing;
    if (prefabTab.Clicked() && editing)
    {
        if (currentPage != prefabPage && CanEditPrefabs(editing))
        {
            RefreshCreatorPrefabs(SelectedCreatorPrefab());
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
    if ((currentPage == seamPage || currentPage == extendPage) && CanEditPrefabs(editing))
        UpdateTrackTools();
}
