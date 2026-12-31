[Setting name="ShotFlix Creator Tools Info"
description="This is an Alpha build and a work in progress. There will be bugs. If you find one, message or tag me on Discord @Shotflix."]
bool showCreatorToolsInfo = false;

const string creatorToolsRepository = "https://github.com/Blueyyyyyy/shotflix-creator-tools";

UI::Window@ builderKitInfo;
UI::Button@ creatorToolsDemos;
array<UI::Text@> builderKitInfoRows;
float builderKitInfoWidth, builderKitInfoHeight;

void AddCreatorToolsInfoRow(const string &in text, int size = 15)
{
    UI::Text@ label = builderKitInfo.AddText(text, size);
    label.SetColor(1, 1, 1, 1);
    label.SetWrap(true);
    builderKitInfoRows.insertLast(label);
    builderKitInfo.NewRow();
}

void BuildCreatorToolsInfo()
{
    @builderKitInfo = UI::CreateWindow();
    builderKitInfo.SetBlocksClicks(false);
    builderKitInfo.SetPadding(14, 12);
    builderKitInfo.SetRowGap(5);
    builderKitInfo.SetBackground(.014f, .018f, .025f, .97f);
    builderKitInfo.SetCornerRadius(12);
    builderKitInfo.zOrder = 900;
    builderKitInfo.visible = false;

    builderKitInfo.StartHeader();
    AddCreatorToolsInfoRow("ShotFlix Creator Tools Info", 19);
    @creatorToolsDemos = builderKitInfo.AddButton("Video Demonstrations at: GitHub");
    creatorToolsDemos.SetTooltip(creatorToolsRepository);
    builderKitInfo.NewRow();

    int guide = builderKitInfo.StartView();
    builderKitInfo.SetScrolling(guide, true);
    AddCreatorToolsInfoRow("Alpha build", 17);
    AddCreatorToolsInfoRow("Creator Tools is still in testing. Save a copy of your map before making big changes. Playtest snapped joins, especially where a flat track meets a half-pipe.");
    AddCreatorToolsInfoRow("Press F2 to open or hide Creator Tools.");

    AddCreatorToolsInfoRow("Box Select", 17);
    AddCreatorToolsInfoRow("Use the dashed-square button to draw a selection box. Drag left to right to select by piece centers, or right to left to include pieces that touch the box. The live count updates as you drag. Select up to 256 pieces and keep the highlight when you switch to Prefabs. Choose Replace, Add, or Remove to control what happens to your existing selection. Use Visible only to skip hidden pieces, or Skip room surfaces to leave walls, floors, and ceilings out. Use Free camera or a preset view. In a preset, hold right-click to look around and use W, A, S, and D to move along the track.");

    AddCreatorToolsInfoRow("Build Inspector", 17);
    AddCreatorToolsInfoRow("Count the pieces on your map and highlight extra copies stacked in the same spot. Review the highlights before deleting. Batch removal keeps one copy per stack when every finish matches. Review different finishes individually and choose which piece to keep. Start pads, checkpoints, and goal rings are protected.");

    AddCreatorToolsInfoRow("Track Notes", 17);
    AddCreatorToolsInfoRow("Keep private notes in folders organized by track. Open a saved folder to read, edit, copy, or delete notes. Use Copy note for short notes, or open Edit note to copy longer or multiline text.");

    AddCreatorToolsInfoRow("Prefabs", 17);
    AddCreatorToolsInfoRow("Save a group by name and place it on a local map with its existing finishes. Rename or delete saved entries, or use Copy placed prefab to make another copy. Use Deconstruct prefab to separate a placed prefab into individual pieces while keeping each piece in place. Use Return Deconstruct to Solid State to group those pieces again. After deconstructing, follow the panel's Ctrl+Z count to undo the entire operation.");

    AddCreatorToolsInfoRow("Snap Pieces", 17);
    AddCreatorToolsInfoRow("Set the piece you want to keep fixed as the anchor. Select the pieces to move and preview how the riding edges will line up before you apply the snap. Use Rotate to preview another orientation at the join. Select the piece with its anchor to try a different connection. After resizing, follow the panel's Ctrl+Z count to undo the entire operation.");

    AddCreatorToolsInfoRow("Extend Build", 17);
    AddCreatorToolsInfoRow("Select the pieces you want to reuse and choose how many to add. Compare up to three layouts. Keep the spacing from your selection, close the gaps with Snap Preview, or bring them back with Restore Spacing. After placing the preview, use Remove Only What Was Added to clear the latest extension. The panel shows how many times to press Ctrl+Z to undo placement.");
    builderKitInfo.ShowView(guide);
}

void LayoutCreatorToolsInfo(bool opening)
{
    float width, height;
    if (!UI::ScreenSize(width, height) || (!opening && width == builderKitInfoWidth && height == builderKitInfoHeight))
        return;

    builderKitInfoWidth = width;
    builderKitInfoHeight = height;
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
    builderKitInfo.SetRect(width * .364f, top, panelWidth, height * .848f - top);
    for (uint i = 0; i < builderKitInfoRows.length(); i++)
        builderKitInfoRows[i].SetWidth(panelWidth - 44);
}

void UpdateCreatorToolsInfo()
{
    bool managerShown = Plugins::ManagerShown();
    bool showInfo = managerShown && showCreatorToolsInfo;
    if (showInfo)
    {
        LayoutCreatorToolsInfo(!builderKitInfo.visible);
        if (creatorToolsDemos.Clicked()) Host::OpenUrl(creatorToolsRepository);
    }
    if (builderKitInfo.visible != showInfo)
        builderKitInfo.visible = showInfo;
    if (!managerShown && showCreatorToolsInfo)
    {
        showCreatorToolsInfo = false;
        Storage::Set("setting.showCreatorToolsInfo", "false");
    }
}
