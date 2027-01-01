# ShotFlix Creator Tools

I made Creator Tools for map builders in Ballest of Them All. Use it to select pieces, clean up stacked duplicates, keep private track notes, save reusable builds, and snap or extend a track.

## Alpha build

This is an Alpha build and a work in progress. There will be bugs. If you find one, message or tag me on Discord @Shotflix. Save a copy of your map before testing a new layout. A snap can line up the connection points and still leave a lip at the sides. Ride the join near both edges before publishing.

## Installation

Creator Tools 0.1.17 requires Plugin Manager host 0.40.1 or later. For a manual install, put the plugin files, including `box-select.png`, directly in a folder named `shotflix-creator-tools` under `Ballest/Binaries/Win64/plugins`, then restart Ballest. Open a local map and press **F2** or click **creator tools** in the footer. Press **F2** again to hide the panel. Use **Minimize** to get the panel out of the way and **+** to restore it.

Turn on **ShotFlix Creator Tools Info** in Plugin Manager Settings for a guide to the tools. The **Video Demonstrations at: GitHub** button below the guide title opens this repository. Turn the switch off to hide the guide.

## Video demos

- [Box Select](#box-select)
- [Build Inspector](#build-inspector)
- [Track Notes](#track-notes)
- [Prefabs](#prefabs)
- [Snap Pieces](#snap-pieces)
- [Extend Build](#extend-build)

## Box Select

Open the dashed-square icon. In **Free camera**, click **Draw selection box**, then hold left-click and drag. In a preset view, drag directly on the map. Presets center on the track or the selected pieces. Use **Focus on selection** to recenter, hold right-click to look around, and use **W**, **A**, **S**, and **D** to move along the track. The presets include **Top down**, **Bottom up**, and four side views.

- **Drag left to right** to select pieces whose centers fall inside the box.
- **Drag right to left** to select pieces whose measured bounds touch the box. Pieces without measurements use their centers.
- The live count shows matching pieces while you drag. After release, the panel shows the total selected, including any whole groups.
- **Through pieces** includes hidden pieces. **Visible only** samples camera collision inside the box. Glass, effects, and overlapping bounds can produce different results from the rendered view. Pieces without measured bounds are skipped in this mode.

Use **Replace selection** to start a fresh selection when the box finds a match. Use **Add to selection** to keep the current highlights and gather pieces across multiple drags or camera views. Use **Remove from selection** to unhighlight the pieces you box over. The remaining pieces stay selected.

By default, Box Select includes all piece types, heights, and view depths. Use **Use selected piece as sample** to filter by type, finish, height, or distance from the camera. **Clear filters** restores the unfiltered settings. Prefab groups stay together. Box Select skips a group if an active filter would pull excluded pieces into the result. You can select up to 256 pieces. If the box or the resulting selection exceeds the limit, your previous selection stays highlighted. Press **Escape** or right-click to cancel a drag.

**Skip room surfaces** leaves broad walls, floors, and ceilings out of the selection. The current selection carries over when you switch from Box Select to another tool.

https://github.com/user-attachments/assets/37e2ca8b-e72b-4db9-ab77-22aca38e478c

## Build Inspector

- **Count pieces** displays the total for the map.
- **Find and highlight** checks stacked pieces across the editor. Ordinary geometry qualifies for batch removal when its transforms and material slots match. Mixed-finish geometry goes to individual review, where you choose the piece to keep. Other pieces must match their saved settings and finishes. Start pads, checkpoints, and goal rings are protected, and the scan skips stacks it cannot verify.
- **Delete highlighted copies** asks for confirmation, then keeps one piece at each position. Other confirmed stacks can be reviewed and deleted one at a time. The editor's Undo restores the deletion.

https://github.com/user-attachments/assets/809819de-145c-41a6-b508-9f1d822d7004

## Track Notes

Choose **Use current track** or type a track name and select **Open named track**. Create a note with a title and body. Use the track and note lists to reopen, edit, or delete your notes. Deleting a track folder asks for confirmation and removes only the notes in that folder.

Notes are stored locally under this plugin's own ID. **Copy note** copies the title and body of a short, single-line note. For longer notes, open **Edit note** and copy the text from the field.

https://github.com/user-attachments/assets/8bf94f47-1f4d-4669-a307-c424b008a625

## Prefabs

On a local map, select at least two pieces, click **Save selection**, and give your prefab a name. Pick a saved entry to place it in another local map, rename it, or delete its saved file. Creator Tools keeps its own prefab library. Placing a saved prefab creates a new editor group. The Prefabs tab explains the local-map requirement when you open it in Create Together.

Select one complete prefab group on the map. **Copy placed prefab** places another copy with its current layout and existing finishes. For a saved prefab placed during this editing session, **Deconstruct prefab** makes up to 128 pieces independently editable at their current positions, rotations, and scales. Creator Tools stages the copies out of view and verifies the layout and existing finishes before replacing the group. The move arrows stay aligned to individual pieces after deconstruction. Use **Return Deconstruct to Solid State** to regroup the pieces from the latest deconstruction at their current positions.

https://github.com/user-attachments/assets/4a0412f0-581b-418e-999a-08df2f3196d3

## Snap and Extend Pieces

### Snap Pieces

Select the piece that should stay fixed and click **Set Anchor**. Select the pieces you want to move by hand or with **Draw selection box**, then click **Preview Snap**. The preview shows how the riding edges meet. When the join looks right, click **Apply Snap**.

Select a joined piece and click **Rotate** to preview another orientation at its current join. Select the joined piece and its anchor together to try a connection at another end. The tool uses the riding edges of supported ramps, tracks, pipes, wedges, and bent pieces to find a fit.

For connected pipes and tubes, click **Rotate** to cycle through quarter-turns. Round openings stay centered. With open half-pipes and quarter-pipes, check the riding surface after turning the piece sideways.

Select one connected piece and click **Lock seam** to keep the join in place while you rotate or resize it. If the piece has more than one neighbor, use **Set Anchor** on the neighbor you want to keep fixed first. Moving the piece, changing the selection, or using Undo releases the lock. If Lock seam moves the piece to keep the join attached, press **Ctrl+Z** twice. The first press undoes the position correction and the second undoes the rotation or resize.

For a smoother entry into a half-pipe, set the flat track as the anchor. The pipe keeps its width and gets a shallower curve. Set the pipe as the anchor to keep its original shape. A deep pipe can stop the ball near the sides.

https://github.com/user-attachments/assets/16d2bf29-2bee-478e-9e22-ab2654dddf90

### Extend Build

Select pieces by hand or with **Draw selection box**, choose a piece count, and click **Preview Extension**. The tool uses the selected geometry to build a continuation. **Next Preview** cycles through up to three valid variations when they are available. Mixed selections that include shapes such as cones or cylinders can repeat their arrangement.

For a spaced route, keep the gaps measured from your selection or choose **Snap Preview** to close them. **Restore Spacing** brings the gaps back before you commit. Use **Place Pieces** to add the preview and **Remove Only What Was Added** to remove the pieces from the latest extension.

https://github.com/user-attachments/assets/83486345-8e17-4267-9f83-81a26900d1b8

### Undo

After extending, deconstructing, or applying a snap that resizes pieces, the panel displays the number of consecutive **Ctrl+Z** presses needed to reverse the whole edit. Ballest records native prefab placement and its cleanup as separate history entries. During those presses you may briefly see an intermediate copy. Finish the sequence before making another edit.

## Bug reports

Tag me in the Ballest of Them All Discord channel @Shotflix with your Plugin Manager version, the tab you were using, and the steps that reproduce the issue.

## Updates

### 0.1.17

Added a Lock seam notice explaining when a position correction takes an extra Ctrl+Z to undo.

### 0.1.16

- Added a warning when **Rotate** previews a sideways half-pipe or quarter-pipe. The ends meet, but the riding surfaces turn 90 degrees. Use **Rotate** again to preview another position.
- Verified the warning on both sideways turns in a full rotation. The quarter-turn options remain available.

### 0.1.15

- Added quarter-turn options for connected tubes, Half Tunnels, matching open pipe profiles, and square connections. Rotate now follows the current orientation so repeated turns can cycle through all four positions.
- Fixed Snap, Extend, and Lock seam on round openings. The join now uses the center of the opening. A straight pipe matches the Half Tunnel's 96-unit diameter and the outside diameter of curved tubes.
- Fixed stretched tubes swapping the wrong dimensions on quarter-turns. The tool now swaps width and height on 90 and 270 degree turns and keeps the direction of the join aligned.
- Matched the depth of connected half-pipes across sizes so the next piece follows the profile of the anchor.
- Fixed original pieces temporarily dropping out of the editor's live list after Undo or **Remove Only What Was Added**. Creator Tools refreshes the list after the edit completes.

### 0.1.14

- Added **Lock seam** for rotation and resizing with the gizmo.
- Improved riding-edge alignment for Snap, Rotate, and Extend, including inverted joins and flat approaches to all three half-pipe sizes.
- Fixed grouped prefab paste and undo handling. Added an alpha notice to the settings guide.

### 0.1.13

- Fixed Ctrl+C and Ctrl+V for grouped prefabs on local maps. Ballest can reset finishes during paste, including the gold doorknob on the Shire house. The plugin verifies the copied layout and saved finishes before replacing a faulty paste.
- Tested two consecutive pastes of a rotated, non-uniformly scaled 56-piece house. Both copies kept the original finishes and stayed separate.
- The group paste check supports up to 100 pieces. The script timeout is now 125 ms.

### 0.1.12

- Fixed overlapping Ctrl+V pastes of grouped prefabs on local maps. When Ballest pastes a group exactly on its source, Creator Tools moves the new group beside it. Repeated pastes get their own space.
- The fix checks the source and copy poses and leaves already-offset pastes alone. It uses the editor’s native move operation without changing materials.

### 0.1.11

- **Box Select.** Large maps prepare their piece list when the tool opens. Dragging measures candidates in small batches and reuses projected positions while the camera stays still.
- **Prefab deconstruction.** Shows progress while separating and checking pieces. The final check verifies the original and replacement IDs without sorting the entire map. Canceling an in-progress deconstruction cleans up staged pieces in batches.

### 0.1.10

- Box Select supports up to 256 pieces and carries the highlights into Prefabs. The sandbox test repeatedly selected and saved both 175-piece Halo characters.
- Batch duplicate removal checks each material slot. Review mixed-finish stacks individually and choose which piece to keep.
- Prefab actions are available on local maps. Create Together shows a note in the Prefabs tab.
- Added undo counts for Extend Build, Deconstruct prefab, and resized snaps. Moved the helper search and cleanup into bounded work and kept deconstruction staging out of view.

### 0.1.9

- Added **Snap Pieces** and **Extend Build** with riding-edge alignment, rotation at an existing join, layout previews, reversible spacing, and one-click removal of the latest extension.
- Added **Skip room surfaces** and kept box selections when switching tools.
- Updated prefab deconstruction to stage copies out of view, keep each piece's move pivot aligned, and regroup the latest deconstruction on request.
- Added **F2**, updated the listing and Settings guide, and linked the guide to the video demos in this repository.
- Requires Plugin Manager host **0.40.1** or later. The core workflows were tested in an offscreen sandbox on **0.40.2**.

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
