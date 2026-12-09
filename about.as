[Setting name="ShotFlix Creator Tools Info"
description="Opens the guide to all three tools."]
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
    AddCreatorToolsInfoRow("See how many pieces are on your map. Find and Highlight marks extra copies stacked in the same spot so you can review them before deleting. It keeps one piece from each stack and protects start pads and goal rings. Use the editor's Undo to bring deleted copies back.");
    AddCreatorToolsInfoRow("Track Notes", 17);
    AddCreatorToolsInfoRow("Keep private notes for each track on your computer. Open a folder for the current track or type a track name to create one. Use the saved track and note lists to find, edit, or copy a short note. Delete a single note or confirm deletion of an entire track folder.");
    AddCreatorToolsInfoRow("Prefabs", 17);
    AddCreatorToolsInfoRow("Save selected pieces as a named build you can place on other maps. Rename or delete saved builds from your list. Select a full prefab you placed this session. Copy placed prefab makes another copy with the same layout and finishes. Deconstruct prefab brings the placed prefab back to separate pieces. Each piece stays where it is, and you can edit or move it on its own. Your saved prefab stays in the library.");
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
    float top = height * .445f;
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
