[Setting name="ShotFlix Creator Tools Info"
description="Shows the Creator Tools guide."]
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
    AddCreatorToolsInfoRow("Box Select", 17);
    AddCreatorToolsInfoRow("Open the dashed-square icon. In Free camera, click Draw selection box and drag with left-click. In a preset, you can drag right on the map. Drag left to right to select piece centers, or right to left to catch pieces whose edges touch the box. The live count shows how many pieces match. Choose Through pieces to include pieces behind other objects, or Visible only to look for exposed pieces using camera collision.");
    AddCreatorToolsInfoRow("Replace selection starts fresh. Add to selection keeps your highlights and adds more pieces. Remove from selection unhighlights the pieces you box over and keeps the rest selected. Switch preset views to reach different parts of the map. Hold right-click to look around and use W, A, S, and D to travel along the track. Use a sample to filter by type, finish, height, or camera distance. Clear filters restores the defaults. Prefab groups stay together, and you can select up to 160 pieces.");
    AddCreatorToolsInfoRow("Build Inspector", 17);
    AddCreatorToolsInfoRow("See how many pieces are on your map. Find and Highlight marks extra copies stacked in the same spot so you can review them before deleting. It keeps one piece from each stack and protects start pads, checkpoints, and goal rings. Delete geometry copies together. Review gameplay and special stacks individually before deleting them. Use editor Undo to bring deleted copies back.");
    AddCreatorToolsInfoRow("Track Notes", 17);
    AddCreatorToolsInfoRow("Keep private notes for each track on your computer. Open a folder for the current track or type a track name to create one. Use the saved track and note lists to find, edit, or copy a short note. Delete a single note or confirm deletion of an entire track folder.");
    AddCreatorToolsInfoRow("Prefabs", 17);
    AddCreatorToolsInfoRow("Save selected pieces as a named build you can place on other maps. Rename or delete saved builds from your list. Select one complete prefab group already on the map. Copy placed prefab makes another copy with the same layout and finishes. Deconstruct prefab separates a prefab placed with Creator Tools during this editing session. Each piece stays where it is, and you can edit or move it on its own. Your saved prefab stays in the library.");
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
        mouseY >= height * .31f && mouseY <= height * .45f &&
        mouseY + height * .06f > top)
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
