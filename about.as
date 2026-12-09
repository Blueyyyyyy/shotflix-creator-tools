[Setting name="ShotFlix Creator Tools Info"
description="Shows a quick guide to the Creator Tools tabs."]
bool showCreatorToolsInfo = false;

UI::Window@ creatorToolsInfo;
array<UI::Text@> creatorToolsInfoRows;
float creatorToolsInfoWidth, creatorToolsInfoHeight;

void AddCreatorToolsInfoRow(const string &in text, int size = 15)
{
    UI::Text@ label = creatorToolsInfo.AddText(text, size);
    label.SetColor(1, 1, 1, 1);
    label.SetWrap(true);
    creatorToolsInfoRows.insertLast(label);
    creatorToolsInfo.NewRow();
}

void BuildCreatorToolsInfo()
{
    @creatorToolsInfo = UI::CreateWindow();
    creatorToolsInfo.SetBlocksClicks(false);
    creatorToolsInfo.SetPadding(14, 12);
    creatorToolsInfo.SetRowGap(5);
    creatorToolsInfo.SetBackground(.014f, .018f, .025f, .97f);
    creatorToolsInfo.SetCornerRadius(12);
    creatorToolsInfo.zOrder = 900;
    creatorToolsInfo.visible = false;

    int guide = creatorToolsInfo.StartView();
    creatorToolsInfo.SetScrolling(guide, true);
    AddCreatorToolsInfoRow("ShotFlix Creator Tools Info", 19);
    AddCreatorToolsInfoRow("Build Inspector", 17);
    AddCreatorToolsInfoRow("Count every piece and highlight stacked duplicates across the editor. For gameplay and other special pieces, the scan also checks saved settings and finishes. Start pads and goal rings are protected. Review highlights before deleting extra copies, and use editor Undo to restore them.");
    AddCreatorToolsInfoRow("Track Notes", 17);
    AddCreatorToolsInfoRow("Open a folder for the current track or enter a track name. Save private notes locally, then choose a track and note to read, edit, copy, or delete. Deleting a track folder removes its notes after confirmation.");
    AddCreatorToolsInfoRow("Prefabs", 17);
    AddCreatorToolsInfoRow("Save a group by name and place it on other maps. Rename or delete saved entries. Select a complete group you placed this session to copy its current layout and finishes or deconstruct it into separate editable pieces in place.");
    creatorToolsInfo.ShowView(guide);
}

void LayoutCreatorToolsInfo(bool opening)
{
    float width, height;
    if (!UI::ScreenSize(width, height) || (!opening && width == creatorToolsInfoWidth && height == creatorToolsInfoHeight))
        return;

    creatorToolsInfoWidth = width;
    creatorToolsInfoHeight = height;
    // The native manager scales differently in smaller windows. Use the switch's
    // click position when opening and a conservative position for keyboard input.
    float top = height * .488f;
    float mouseX, mouseY;
    if (opening && Input::MousePosition(mouseX, mouseY) &&
        mouseX >= width * .53f && mouseX <= width * .67f &&
        mouseY >= height * .31f && mouseY <= height * .45f)
        top = mouseY + height * .06f;

    float panelWidth = width * .436f;
    creatorToolsInfo.SetRect(width * .364f, top, panelWidth, height * .848f - top);
    for (uint i = 0; i < creatorToolsInfoRows.length(); i++)
        creatorToolsInfoRows[i].SetWidth(panelWidth - 44);
}

void UpdateCreatorToolsInfo()
{
    bool managerShown = Plugins::ManagerShown();
    bool showInfo = managerShown && showCreatorToolsInfo;
    if (showInfo)
        LayoutCreatorToolsInfo(!creatorToolsInfo.visible);
    if (creatorToolsInfo.visible != showInfo)
        creatorToolsInfo.visible = showInfo;
    if (!managerShown && showCreatorToolsInfo)
    {
        showCreatorToolsInfo = false;
        Storage::Set("setting.showCreatorToolsInfo", "false");
    }
}
