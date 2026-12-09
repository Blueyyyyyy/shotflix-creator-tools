# ShotFlix Creator Tools

I made Creator Tools for map builders in Ballest of Them All. It combines an inspector for stacked duplicates, private track notes, and a prefab library.

## Installation

Creator Tools requires Plugin Manager host 0.38.0 or later. For a manual install, put the plugin files directly in a folder named `shotflix-creator-tools` under `Ballest/Binaries/Win64/plugins`, then restart Ballest. Open a local map and click **creator tools** in the footer. Use **Minimize** to get the panel out of the way and **+** to restore it.

Turn on **ShotFlix Creator Tools Info** in Plugin Manager Settings to read a guide to the three tabs. Turn the switch off to hide it.

## Build Inspector

- **Count pieces** displays the total for the map.
- **Find and highlight** checks stacked pieces across the editor. Ordinary geometry can match even when its finishes differ. Other pieces must also match their saved settings and finishes. Start pads and goal rings are protected, and the scan skips stacks it cannot verify.
- **Delete highlighted copies** asks for confirmation, then keeps one piece at each position. The editor's Undo restores the deletion.

## Track Notes

Choose **Use current track** or type a track name and select **Open named track**. Create a note with a title and body. Use the track and note lists to reopen, edit, or delete your notes. Deleting a track folder asks for confirmation and removes only the notes in that folder.

Notes are stored locally under this plugin's own ID. **Copy note** copies the title and body of a short, single-line note. For longer notes, open **Edit note** and copy the text from the field.

## Prefabs

Select at least two pieces, click **Save selection**, and give your prefab a name. Pick a saved entry to place it in another local map, rename it, or delete its saved file. Creator Tools keeps its own prefab library.

Select the complete group placed with Creator Tools during the current editing session. **Copy placed prefab** places another copy with its current layout and existing finishes. **Deconstruct prefab** makes up to 128 pieces independently editable at their current positions, rotations, and scales. Creator Tools keeps the saved prefab available and requires a verifiable match before replacing the group.

## Bug reports

Tag me in the Ballest of Them All Discord channel @Shotflix with your Plugin Manager version, the tab you were using, and the steps that reproduce the issue.

## Updates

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
