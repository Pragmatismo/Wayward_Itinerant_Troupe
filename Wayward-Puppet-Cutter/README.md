# Wayward · Puppet Cutter

A local drawing desk for making a jointed paper puppet from one illustration. 

## Start

Python 3.10+, Tk, and Pillow 9.2+ are needed.

**Linux Mint / Ubuntu:** Install the two desktop packages if necessary:

    sudo apt install python3-tk python3-pil.imagetk

Then, from the extracted folder:

    python3 workshop.py

**Windows:** Install Python with Tcl/Tk enabled, open a terminal in the extracted folder, run `py -m pip install -r requirements.txt`, then `py workshop.py`.  
**macOS:** With a Python installation that includes Tk, run `python3 -m pip install -r requirements.txt` in a virtual environment, then `python3 workshop.py`.

On the first launch the app copies the sample into `projects/First puppet/`, and opens that working copy. If the optional `sample/` project is absent, it starts a new project with the included censored practice image. The original artwork is untouched. To return to another project use **Open…** and select its `puppet.json`, or run `python3 workshop.py "/path/to/project"`.

## Files

To make manual image edits after cutting a character, such as touching up areas around joints - open the **Pieces folder** and select an image e.g. `right_forearm.png` edit then export over the same PNG **without trimming or resizing the canvas**. Then Click **Reload edited PNGs** and it will pull in from the pieces folder - 

**Save project** stores the current pose. 

**Save posed PNG…** gives you a transparent portrait, including parts outside the original frame. 

**Export cropped rig** builds small, tightly cropped pieces and a JSON file with pivots and sockets.

## Cut your own character

**New image…** takes a PNG, JPEG or WebP, then an **empty folder** for its project. Choose front or back; “left” is always the character’s own left. Use one view per project. A transparent source makes the outer edges easiest, but a painting with a background is possible: only what you trace is included. The source file you picked is never changed. Maximum input is 4096 px per side and 6 megapixels total.

**1 · Skeleton.** New characters start with the human skeleton: 15 bones, with the torso rooted near the sternum. Front and rear hair are in the separate **Connection points** section. Drag a round joint or square bone endpoint to fit the illustration. **Fit skeleton to box…** scales the current skeleton into a rectangle around the figure. **Show background image** lets you work against a plain desk.

Select a bone to rename it, split it into two, or remove its node. Removing a node reconnects its children to the removed bone's parent joint. The root is removed with **Clear skeleton…**. To add a bone, choose the selected bone's start or end joint, click **Add bone…**, give it a name, and click its new endpoint. After clearing the skeleton, click twice to place the new torso. Escape cancels placement. New names use stable internal IDs, so renaming never renames painted files.

**Add connection point…** creates an attachment under the selected bone; click its location on the image. Its offset follows the parent's movement and rotation, and it has no required cut-out or tab. **Show connection points** toggles these markers in the view. Older projects retain any already-cut hair artwork as optional connector artwork. The existing rear-hair hanging option is preserved; new connection points follow rotation by default.

**Load skeleton from puppet…** reads another `puppet.json` and fits its bones, names and connection points to this image's canvas. It starts new outlines and poses in both rig types after confirmation, without copying the other puppet's artwork. **Load human skeleton…** restores the human template. Skeleton replacement, clearing and edits can be undone.

Choose **Rig Type → Pin Joints** for circular tabs, or **Morphed** for a segmented mesh. The skeleton and joint locations are shared. Each rig type keeps its own outlines, rotation limits, pose, generated cuts, painted PNGs and cropped export. Switching types does not delete the other rig's settings or files. Save project stores both, including the selected rig type.

**2 · Pins.** Drag pins onto the joints in your painting. In **Pin Joints**, the golden square beside the selected pin resizes its circular tab; you can also enter the radius in source pixels. Both connected pieces use the same centre and radius. Start with a circle that fits just inside the narrower of the two parts, then test a bend. Radius 0 disables the tab. The torso root moves the puppet and has no overlap circle. In **Morphed**, join lines replace circular tabs. The angle limits in this tab apply to the selected rig type, with clockwise positive.

**3 · Outline.** Select a named bone in the inspector. Click around its visible perimeter; a third point closes the shape and more clicks extend it. Drag a vertex to refine it, Shift-click near an edge to insert a point, or right-click a vertex to remove it. Use **Add another outline** for detached regions of the same bone. **Snap to other outlines** helps adjoining edges meet; turn it off for tight detail. **Highlight unassigned pixels** shows which painted areas have not been claimed (on an opaque source, it highlights the background too). A bone can remain blank. Connection points do not need outlines.

The first switch to **Morphed** seeds rough segmented regions around the skeleton. Refine these to the artwork. The default torso has five labelled shared edges: neck, both upper arms and both thighs. Each child region uses the exact same join line as its parent. Select a join in the inspector or click its line, then drag either blue endpoint. Both regions update together. Join lines may be placed at any angle or offset from their joint. Add or remove ordinary vertices between joins to follow the silhouette; shared join endpoints remain part of both regions. **Reset this region…** restores just the selected bone's basic region while retaining its joins; **Regenerate segmented regions…** rebuilds all Morphed regions. After changing the skeleton, review the affected regions and recut.

In Morphed, each join is one complete outline edge. Its two neighbouring segments traverse that edge in opposite directions. Every boundary point has exactly two connections, and regions have separate, non-overlapping interiors. The default shoulder joins run from shoulder to armpit; the torso connects their upper ends to the corresponding ends of the neck join. **Click near an ordinary outline edge to insert a point** (Shift is optional), then drag to refine it. Points are inserted between the nearest existing neighbours, rather than appended across the region. A move that would cross a boundary, collapse a join or overlap another region stops at the last valid outline; the status bar explains why.

Older template connections are repaired on open where possible, while hand-positioned joins and traced ordinary points are retained. The original geometry is kept in `rigs.morphed.boundaryRepairBackup` in the project JSON. **Repair boundary connections** also checks outlines traced with older versions. Review repaired outlines and update the cuts before posing or exporting.

Each join has a **falloff in source pixels for each side**. For example, shoulder **Upper Arm 0 / Torso 50** keeps the upper arm rigid, rotates the common seam with the arm, and drags the torso texture toward that seam. The influence diminishes smoothly to zero 50 source pixels away. If both sides have positive falloff, both deform toward a common seam; their falloff values weight its rotation. Two zero values keep both regions rigid. Changing falloff does not require recutting the pieces.

**Cut / update pieces.** Each traced pixel belongs to one piece. If Pin Joints outlines overlap, the part nearer the viewer in the neutral drawing order gets the pixel. In Pin Joints, adjacent traced pieces get circular tabs where there is nearby art at their shared pin. The tabs use traced source colours where available and simple underpainting elsewhere. A pin that is far from its part won't produce a floating disc. Use **Pose → Highlight generated tab areas** to inspect the last cut's added areas. Morphed cuts validate the non-overlapping boundaries and use the segmented outlines directly, without added circles. Keep edits to Morphed PNGs inside their traced regions; expand the region and recut when more area is needed.

**4 · Pose.** Both rig types use the same local bone rotation controls and inherited chain movement: a shoulder carries the whole arm, a forearm carries the hand, and a thigh carries the shin and foot. Drag a piece, select a bone or connection marker, or use the angle box. Pin Joints rotates pieces around their shared pins. Morphed rotates each region and warps its pixels near the shared join lines. Root dragging moves the whole puppet. **Save project** remembers a separate pose for each rig type; export as many still portraits as you want.

**Navigation:** Mouse wheel or +/− zooms, middle-drag pans, **Fit** frames the puppet. Ctrl+S saves; Ctrl+Z / Ctrl+Y undo/redo up to 60 skeleton, rig-type, pin, outline, join and pose edits. Escape exits box or bone-placement mode. The inspector has scrollbars for long skeletons and additional controls. **Neutral pose** resets the active rig's angles, translation and depth switches; it does not affect cuts, paint or the other rig's pose.

Beside **Undo / Redo**, **Background** shows or hides the source image in the editing tabs. **Solid fills** gives every segment a different opaque colour, including parts of its traced area outside the painted silhouette. Use either toggle independently to inspect the cut-out boundaries. In Pose, solid fills colour the cut pieces. These display options do not change saved artwork, cuts or exports.

## What to edit, and what is generated

| Path in a project | Purpose |
| --- | --- |
| `source.png` | Copy of the original, at native size. |
| `puppet.json` | Version 2 project: facing, editable bones, connection points, shared pins and radii, selected rig type, both rigs' shapes, limits, poses, cut fingerprints, and Morphed join lines/falloff. Version 1 projects migrate on open. |
| `pieces/*.png` | **Paint here.** Full-source-canvas transparent PNGs. Keep the canvas dimensions and the position of the art. |
| `generated/*.png` | Most recent automatic cut for each part, retained for comparison even if the working PNG has hand edits. |
| `tabs/*.png` | Generated grayscale masks marking added overlap; diagnostic only. |
| `rig/rig.json` and `rig/*.png` | Game-facing export. Cropped PNGs, original neutral origins, per-piece pivots and sockets, parent links, limits, pin radii, layer order and current pose. |
| `morphed/pieces/`, `morphed/generated/`, `morphed/tabs/` | Independent Morphed working pieces and cut candidates. Tab masks are empty in this mode. |
| `morphed/rig/` | Independent Morphed export, including shared join geometry, falloff, regions, skeleton and pose. |

A recut protects a **changed working PNG as a whole**. If you later move its outline or resize its tab, the revised cut is in `generated/`; copy any changes you want into your painted version, or replace your working PNG with that candidate to return to automatic updates. It does not merge pixels across manual and generated versions. Reload reads the whole `pieces/` directory without changing your pose. If an external editor trims a PNG, reload names that piece and leaves the last good preview in place. Restore the canvas and try again. Save your external edit before clicking reload. Re-export after repainting or changing the pose if you want an up-to-date `rig/`.

The version 2 exporter stores a cropped PNG's neutral top-left in `origin`. Its `pivot` and `sockets` are in that PNG's local coordinates: adding `origin` gives the position on the unposed source. Missing art is allowed (its transform still carries descendants). Each part identifies whether it is a bone or connector. New characters have 15 human bones and two hair connection points; custom skeletons can have other names and counts. A runtime consuming Morphed exports must implement the included join/falloff deformation; **Save posed PNG…** provides the already-rendered result.

## Verify the core locally

    python3 -m unittest -v

These tests run without a display. They exercise cutting, image ownership, joint overlap, inherited transforms, hair and depth switches, external edit preservation, resizing errors, skeleton edits and import, v1 migration, independent rigs and exports, shared boundaries, and pixel-level mesh deformation. The traveller registration test runs when the optional sample project is present. Segmented regions are an editable geometric starting point; there is no automatic image segmentation, animation timeline or garment system.
