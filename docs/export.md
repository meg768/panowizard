# Export

Open **Export** and choose:

- **Save JPEG…** for a compact panorama image.
- **Save PNG…** for a lossless panorama image.
- **Save PSD…** for a layered panorama in Photoshop format.

Saving the project with **File → Save** (⌘S) also creates or replaces a self-contained interactive HTML viewer next to the `.pw` project whenever a panorama is available. There is no separate HTML Save button or opt-in setting. Existing HTML with the same project basename is replaced without an overwrite prompt.

![Current export options](Images/Examples/a-export.jpg)

## Image size and quality

JPEG, PNG and PSD use the **2:1 equirectangular** format: the whole sphere laid out as a rectangle. It looks stretched in an ordinary image viewer.

**Size: Original** preserves the full-resolution panorama created and stored in your project. Export applies your patches and adjustments without stitching again. **4096 px** and **2048 px** produce smaller image exports. **JPEG Quality** affects JPEG only.

In the PSD, the stitched panorama is the bottom layer and each retouch patch has its own transparent layer. Disabled patches start hidden. Adjustments are baked into the layers. Choose a smaller size if the export exceeds the PSD size limit.

Older projects keep their existing panorama dimensions. To obtain more detail from their source images, create the panorama again. A new Create clears existing patches and resets adjustments, so preserve a copy of a finished project before doing so.

![Example A as a flat 2:1 panorama](Images/Examples/a-panorama.jpg)

## Interactive viewer

HTML embeds a JPEG image. Choose **Size** in the Interactive Panorama section:

| Size | Maximum width |
| --- | --- |
| Small | 4096 px |
| Medium | 8192 px |
| Large | 12288 px |
| Original (default) | Saved panorama width |

Smaller panoramas are not enlarged. The app remembers the Interactive Panorama size for future exports and publishing, across projects and app restarts. **JPEG Quality** offers **Normal** (82%, default), **High** (92%), and **Maximum** (98%). Higher quality produces larger files. The HTML size and quality choices are independent of the Panorama Image settings; the full-resolution panorama in your project is preserved.

Before saving the project, use **Drag to turn the camera** to make dragging turn the viewing direction, or **Scroll down to zoom in** to choose downward scrolling for zooming in. Pinch zoom keeps its normal direction. Both switches are off by default. Both choices are saved globally for future exports, not in the project. The exported viewer uses your chosen directions.

The HTML file includes the panorama and opens in a browser with WebGL 2 support, without extra image files. It starts at the direction and zoom chosen in Preview. Drag to look around and scroll or pinch to zoom. On touchscreens, drag with one finger to look around and pinch with two fingers to zoom. Saving HTML does not publish it online. The viewer divides the exported image into texture tiles for display, preserving the selected resolution even when the whole image is wider than a single GPU texture. Large panoramas also produce larger HTML files and use more browser memory.

Enabled patches and global adjustments are included in exports. Project Save, Save As, and saving before closing all update the HTML alongside the editable `.pw` project. macOS may request access to the project folder once to allow writing the sibling HTML file. Projects without a panorama can be saved without an HTML file.

## Publish to your own server

Choose **Publish…** in Interactive Panorama to upload the same interactive viewer using SFTP. Enter the hostname, port (normally 22), username, password, existing **Remote Directory**, and optional **Public Base URL**. Hostname also accepts a pasted HTTP or HTTPS address. These fields are always visible and are remembered automatically when you click **Publish**; there is no separate save step. **Close** discards edits made since the last Publish. One connection is saved locally, including the password, without Keychain encryption.

**Folder** is relative to Remote Directory, for example `2026/12` or `2006/07/Toscana`. For a new destination, PanoWizard suggests `YYYY/MM` from the photo's capture date when available. Saved publication destinations are retained. Leave Folder empty to publish directly inside Remote Directory. Missing subfolders are created automatically; absolute paths and `.` or `..` components are not allowed.

**Name** contains only the filename, for example `panorama.html`. PanoWizard adds `.html` when the extension is omitted and uses the project name if the field is empty. Put any subfolders in Folder. The account needs permission to create folders and write files.

PanoWizard stores the publication destination in the project when you click Publish. Save the `.pw` project normally to keep it with the project, including when copying it to another Mac. The dialog uses the destination saved in the opened project, or suggests one from that project's name and photo date. Older locally remembered destinations are not imported automatically. Opening the dialog does not change the project's saved destination. Verify the server's SSH public key on the first connection before trusting it. A changed key stops publishing. Keep the dialog open until **Uploaded successfully.** appears. If you provide a **Public Base URL**, the message includes a clickable link to the uploaded panorama. Set it to the website folder corresponding to Remote Directory. PanoWizard adds the destination with URL-encoded components, including spaces and Swedish characters. The link opens in your default browser.

The HTML size, quality, navigation, patches and adjustments follow the same settings as the local HTML created when saving the project.

Publishing always creates and uploads both the interactive HTML and a matching JPEG thumbnail. Publish renders the exported interactive viewer at its saved initial camera and field of view into a 640 × 360 perspective JPEG (quality 80). The JPEG uses the HTML basename and is uploaded to the same directory. A companion JPG is used automatically by Panorama Browser after refresh. There is no thumbnail setting.

If the HTML file already exists, PanoWizard asks once before uploading. Choose **Replace** to publish both files or **Cancel** to leave the destination as it is. An existing JPEG thumbnail is replaced automatically when publishing proceeds. JPEG data is uploaded under a temporary hidden name and renamed after the transfer completes. PanoWizard preserves an existing JPEG during replacement and restores it if the final rename fails. **Uploaded successfully.** appears after both files have been published. If HTML succeeds and JPEG publishing fails, the dialog reports the partial result. Rendering uses built-in macOS WebKit and the actual exported HTML, including adjustments.

For a square planet image, see [Little Planet](HowTo/LittlePlanet/index.html).

[Back to PanoWizard Help](index.html)
