# ShotFlix Creator Tools

I made Creator Tools for map builders in Ballest of Them All. It combines box selection, an inspector for stacked duplicates, private track notes, and a prefab library.

## Installation

Creator Tools requires Plugin Manager host 0.39.0 or later. For a manual install, put the plugin files, including `box-select.png`, directly in a folder named `shotflix-creator-tools` under `Ballest/Binaries/Win64/plugins`, then restart Ballest. Open a local map and click **creator tools** in the footer. Use **Minimize** to get the panel out of the way and **+** to restore it.

Turn on **ShotFlix Creator Tools Info** in Plugin Manager Settings to read a guide to the tools. Turn the switch off to hide it.

## Box Select

Open the dashed-square icon. In **Free camera**, click **Draw selection box**, then hold left-click and drag. In a preset view, drag directly on the map. Presets center on the track or the selected pieces. Use **Focus on selection** to recenter, hold right-click to look around, and use **W**, **A**, **S**, and **D** to move along the track. The presets include **Top down**, **Bottom up**, and four side views.

- **Drag left to right** to select pieces whose centers fall inside the box.
- **Drag right to left** to select pieces whose measured bounds touch the box. Pieces without measurements use their centers.
- The live count shows matching pieces while you drag. After release, the panel shows the total selected, including any whole groups.
- **Through pieces** includes hidden pieces. **Visible only** samples camera collision inside the box. Glass, effects, and overlapping bounds can produce different results from the rendered view. Pieces without measured bounds are skipped in this mode.

Use **Replace selection** to start a fresh selection when the box finds a match. Use **Add to selection** to keep the current highlights and gather pieces across multiple drags or camera views. Use **Remove from selection** to unhighlight the pieces you box over. The remaining pieces stay selected.

By default, Box Select includes all piece types, heights, and view depths. Use **Use selected piece as sample** to filter by type, finish, height, or distance from the camera. **Clear filters** restores the unfiltered settings. Prefab groups stay together. Box Select skips a group if an active filter would pull excluded pieces into the result. You can select up to 160 pieces. Press **Escape** or right-click to cancel a drag.

## Build Inspector

- **Count pieces** displays the total for the map.
- **Find and highlight** checks stacked pieces across the editor. Ordinary geometry can match even when its finishes differ. Other pieces must also match their saved settings and finishes. Start pads, checkpoints, and goal rings are protected, and the scan skips stacks it cannot verify.
- **Delete highlighted copies** asks for confirmation, then keeps one piece at each position. Other confirmed stacks can be reviewed and deleted one at a time. The editor's Undo restores the deletion.

## Track Notes

Choose **Use current track** or type a track name and select **Open named track**. Create a note with a title and body. Use the track and note lists to reopen, edit, or delete your notes. Deleting a track folder asks for confirmation and removes only the notes in that folder.

Notes are stored locally under this plugin's own ID. **Copy note** copies the title and body of a short, single-line note. For longer notes, open **Edit note** and copy the text from the field.

## Prefabs

Select at least two pieces, click **Save selection**, and give your prefab a name. Pick a saved entry to place it in another local map, rename it, or delete its saved file. Creator Tools keeps its own prefab library. Placing a saved prefab creates a new editor group.

Select one complete prefab group on the map. **Copy placed prefab** places another copy with its current layout and existing finishes. For a saved prefab placed during this editing session, **Deconstruct prefab** makes up to 128 pieces independently editable at their current positions, rotations, and scales. Creator Tools keeps the saved prefab available and requires a verifiable match before replacing the group.

## Bug reports

Tag me in the Ballest of Them All Discord channel @Shotflix with your Plugin Manager version, the tab you were using, and the steps that reproduce the issue.

## Updates

### 0.1.8

- Added Box Select with seven camera views, bounded preset movement, sample filters, and Replace, Add, and Remove modes.
- Drag direction switches between selecting piece centers and touching bounds. The drag shows a live match count and offers a Visible only filter.
- Improved duplicate checks. Start pads, checkpoints, and goal rings are protected. Ordinary geometry can be cleaned up in batches, and other verified stacks can be reviewed individually.
- Copy a complete prefab group already on the map, including groups placed in a previous editing session.
- Tested on host 0.39.0 with layered pieces, six preset views, mixed-finish groups, and a 4,225-piece stress map.
- Updated the Settings guide to explain drag directions, the live count, and how to keep or remove highlights between drags.

### 0.1.4

I expanded the Settings guide in plain language so builders can find the key Inspector, Track Notes, and Prefabs actions. This release includes the ShotFlix map editor blueprint icon.

### 0.1.3

I added the ShotFlix map editor blueprint icon for Creator Tools.

### 0.1.2

I extended duplicate detection to more editor categories and added a saved-settings check for pieces outside ordinary geometry.

### 0.1.1

I added the editor's glossy shapes and tubes to Find and Highlight. The Inspector now includes stacked copies of these pieces in its scan.

### 0.1.0

I brought Build Inspector, Track Notes, and Prefabs from Builder Kit into a standalone plugin. Creator Tools focuses on map organization and reuse. It has its own settings, notes, and prefab library.
