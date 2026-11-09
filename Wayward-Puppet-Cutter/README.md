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

On the first launch the app copies the sample into `projects/First puppet/`, and opens that working copy. The shipped `sample/` is untouched. To return to another project use **Open…** and select its `puppet.json`, or run `python3 workshop.py "/path/to/project"`.

## Files

To make manual image edits after cutting a character, such as touching up areas around joints - open the **Pieces folder** and select an image e.g. `right_forearm.png` edit then export over the same PNG **without trimming or resizing the canvas**. Then Click **Reload edited PNGs** and it will pull in from the pieces folder - 

**Save project** stores the current pose. 

**Save posed PNG…** gives you a transparent portrait, including parts outside the original frame. 

**Export cropped rig** builds small, tightly cropped pieces and a JSON file with pivots and sockets.

## Cut your own character

**New image…** takes a PNG, JPEG or WebP, then an **empty folder** for its project. Choose front or back; “left” is always the character’s own left. Use one view per project. A transparent source makes the outer edges easiest, but a painting with a background is possible: only what you trace is included. The source file you picked is never changed. Maximum input is 4096 px per side and 6 megapixels total.

**1 · Pins.** Start with an upright figure with a little space between the limbs. For an opaque painting with large margins, click **Fit template to box…** and drag a rectangle around the full figure. Then drag the pins onto the joints in your painting. The golden square beside the selected pin resizes its circular tab; you can also enter the radius in source pixels. Both connected pieces use the same centre and radius. Start with a circle that fits just inside the narrower of the two parts, then test a bend. Radius 0 disables the tab. The torso root moves the puppet and has no overlap circle. The angle limits are local to the neutral pose, with clockwise positive.

**2 · Outlines.** Select a named part in the inspector. Click around its visible perimeter; a third point closes the shape and more clicks extend it. Drag a vertex to refine it, Shift-click near an edge to insert a point, or right-click a vertex to remove it. Use **Add another outline** for detached regions of the same part, such as two rear locks of hair. **Snap to other outlines** helps adjoining edges meet; turn it off for tight detail. **Highlight unassigned pixels** shows which painted areas have not been claimed (on an opaque source, it highlights the background too). A part can remain blank. You can cut and pose a single arm chain before tracing the rest of the figure.

**3 · Cut / update pieces.** Each traced pixel belongs to one piece. If outlines overlap, the part nearer the viewer in the neutral drawing order gets the pixel. Adjacent traced pieces get circular tabs where there is nearby art at their shared pin. The tabs use traced source colours where available and simple underpainting elsewhere. A pin that is far from its part won’t produce a floating disc. Use **Pose → Highlight generated tab areas** to inspect the last cut’s added areas. When a raised arm reveals a hidden armpit, or a tilted head reveals the back of the neck, paint that missing anatomy in the PNG for the piece it belongs to. A flat picture cannot supply hidden detail.

**4 · Pose, inspect, touch up, reload.** A shoulder carries the entire arm, a forearm carries the hand, and a thigh carries the shin and foot. Front and rear hair each have their own pin; select **Rear Hair** to choose whether it hangs down as the head leans or rotates with the head. Its position follows the head either way. No animation timeline is needed: **Save project** remembers one pose; export as many still portraits as you want.

**Navigation:** Mouse wheel or +/− zooms, middle-drag pans, **Fit** frames the puppet. Ctrl+S saves; Ctrl+Z / Ctrl+Y undo/redo up to 60 pin, outline and pose edits. Escape exits template-box mode. Use the angle box if a small piece is difficult to grab. **Neutral pose** resets angles, translation and depth switches; it does not affect cuts or paint.

## What to edit, and what is generated

| Path in a project | Purpose |
| --- | --- |
| `source.png` | Copy of the original, at native size. |
| `puppet.json` | Editable project: facing, pins and radii, traced shapes, angle limits, current pose, and fingerprints of the last generated pieces. |
| `pieces/*.png` | **Paint here.** Full-source-canvas transparent PNGs. Keep the canvas dimensions and the position of the art. |
| `generated/*.png` | Most recent automatic cut for each part, retained for comparison even if the working PNG has hand edits. |
| `tabs/*.png` | Generated grayscale masks marking added overlap; diagnostic only. |
| `rig/rig.json` and `rig/*.png` | Game-facing export. Cropped PNGs, original neutral origins, per-piece pivots and sockets, parent links, limits, pin radii, layer order and current pose. |

A recut protects a **changed working PNG as a whole**. If you later move its outline or resize its tab, the revised cut is in `generated/`; copy any changes you want into your painted version, or replace your working PNG with that candidate to return to automatic updates. It does not merge pixels across manual and generated versions. Reload reads the whole `pieces/` directory without changing your pose. If an external editor trims a PNG, reload names that piece and leaves the last good preview in place. Restore the canvas and try again. Save your external edit before clicking reload. Re-export after repainting or changing the pose if you want an up-to-date `rig/`.

The exporter stores a cropped PNG’s neutral top-left in `origin`. Its `pivot` and `sockets` are in that PNG’s local coordinates: adding `origin` gives the position on the unposed source. Missing art is allowed (its transform still carries descendants). Each view has 17 named slots: torso/root, neck, head, two hair layers, upper arm/forearm/hand on each side, thigh/shin/foot on each side.

## Verify the core locally

    python3 -m unittest -v

These tests run without a display. They exercise cutting, image ownership, joint overlap, rotations and inherited transforms, hair and layer switches, external edit preservation, resizing errors, and the shipped traveller’s neutral registration. This version has no automatic segmentation, animation or garment system.
