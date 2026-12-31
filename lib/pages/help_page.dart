// SPDX-License-Identifier: AGPL-3.0-only

import 'package:help_page/help_page.dart';
import 'package:material_ui/material_ui.dart';

const _manualHtml = '''
<p>Kartinki helps to generate images with
<a href="https://github.com/mcmonkeyprojects/SwarmUI">SwarmUI</a>.</p>
<p>Kartinki supports generating images and videos.
In this manual, the word "images" is used, but it means "images and videos".</p>

<h2>Quick Start</h2>
<ol>
<li>Start SwarmUI with Host = 0.0.0.0 (Server > Server Configuration > Network > Host)</li>
<li>Get LAN IP of the SwarmUI instance from Server > Server Info > Local Network</li>
<li>Put this IP into Kartinki: Settings > Base URL</li>
<li>Open the side menu and press Add folder</li>
<li>In the folder params window choose a model and set up other options</li>
<li>Write your prompt in the prompt field, then press the play button</li>
</ol>

<h2>Main Menu</h2>
<h3>Params</h3>
<p>
Opens a parameters for the current folder.
Each folder has its own parameters.
By default, it shows only enabled parameters.
Uncheck the "only enabled" checkbox to see all parameters.
Most parameters are taken straight from the SwarmUI as is,
therefore there is no guarantee that any particular parameter will work or even make sense in Kartinki.
</p>

<h3>LoRAs</h3>
<p>
Allows to choose LoRAs for the current folder.
Add a LoRA by picking it from the dropdown menu.
Remove it by swiping it to the left.
Press the save button at the bottom right to save the list of LoRAs.
</p>

<h3>Gallery</h3>
<p>
Enter the fullscreen gallery mode.
Swipe left and right to move between images.
Double-tap to allow zooming and panning.
While zooming and panning is active, you can't swipe between images.
Zoom back to the initial preview size to return back to swiping.
Navigate back to exit the gallery.
</p>

<h3>Rename</h3>
<p>
Rename the current folder.
The new name must be a valid folder name and not the name of any existing folder.
Leading and trailing spaces are truncated before saving.
</p>

<h3>Clean</h3>
<p>
Remove all non-favorite images from the current folder.
</p>

<h3>Delete</h3>
<p>
Delete this folder and all of its images.
</p>

<h3>Export</h3>
<p>
Export all data as a ZIP file.
It exports the following from all the folders:
</p>
<ul>
<li>all images</li>
<li>the params that were used to generate each image (as a JSON file per generated image)</li>
<li>all images that were used as prompts</li>
<li>favorites data (as a JSON file per folder)</li>
</ul>

<h3>Help</h3>
<p>
Opens this page.
</p>

<h2>Bottom controls</h2>
<ul>
  <li><widget name="copy-prompt"></widget> -
    Tap to copy the prompt, the negative prompt amd the prompt images
    of the selected generated image into the edit fields.
    Long tap to choose what to copy.</li>
  <li><widget name="generate"></widget> -
    Tap to generate a new image.
    If there are any prompts in the queue, the new prompt will be added to the end of the queue.</li>
  <li><widget name="cancel"></widget> -
    Tap to stop generating the current image. This will stop the queue. The prompt will still remain in the queue.
    Long tap to stop generating the current image, remove its prompt from the queue and proceed to generate the next image in the queue.</li>
  <li><widget name="delete"></widget> -
    Long tap to remove the selected generated image.
    Favorite images cannot be removed this way.</li>
  <li><widget name="favorite"></widget> -
    Tap to add or remove the selected image from favorites.</li>
  <li><widget name="menu"></widget> -
    Opens the bottom menu.</li>
</ul>

<h3>Bottom menu</h3>
<ul>
<li><strong>Add image</strong> -
  add an image to the prompt.
  Some models may ignore images in prompts.</li>
<li><strong>Batch process images</strong> -
  pick multiple images, and set common prompt and negative prompt.
  The uploaded images will be processed one by one according to the prompts.</li>
<li><strong>Add photo</strong> -
  open a camera app and take a photo to use as a prompt image.</li>
<li><strong>Edit current</strong> -
  add the current generated image as a prompt image to the current prompt.</li>
<li><strong>Info</strong> -
  view parameters that were used to generate the current image.
  In the info window you can swipe left and right between generated images.</li>
<li><strong>Save</strong> -
  various options to save, share or export the current image.</li>
</ul>

<h2>Main window</h2>
There are three ways to view the images.
<ul>
<li><strong>Single image</strong> -
  there is one image on the screen, and its prompts are visible.
  Long prompts can be scrolled up and down.
  Double tap on the image to switch to the multi-image view.
  Single tap to switch to the gallery mode, unless it's a video.
  Single tap on a video will start or pause it.
  Tap and hold to see the first prompt image.
  Double Tap on an attached prompt image, to remove it.
  Long tap and drag to reorder a prompt image</li>
<li><strong>Multi-image</strong> -
  Images will be arranged into a grid if thumbnails.
  Favorite images have a red border.
  Tap to switch to the single image mode.</li>
<li><strong>Gallery</strong> -
  Explained above.</li>
</ul>

<h3>Queue</h3>
<p>When there are images that need to be generated, including the currently generating one,
there will be a small popup badge in the top right corner.
It shows a number of the images that still need to be generated,
the current queue status,
and the progress of the current image.</p>
<p>Tap to pause/resume the queue.
Long tap to open queue details, where you can remove individual items.</p>

<h3>Miscellaneous</h3>
<p>Kartinki acts as a document provider on Android.
It means that when you open some other application and try uploading a file into it,
the "pick a file" dialog may present an option to pick a file directly from Kartinki.</p>
<p>If the image generation is ongoing, the screen won't turn off by itself.
This prevents the phone from going to sleep mode.
However, Kartinki can work in background
if you just minimize the app and even if the screen is off too.
Though it's not guaranteed.
And the processing will stop if you exit the app.
</p>
''';

void showHelpPage(BuildContext context) {
  Navigator.push<void>(
    context,
    MaterialPageRoute(builder: (context) => HelpPage(
      appTitle: 'Kartinki',
      githubAuthor: 'alkatrazstudio',
      githubProject: 'kartinki',
      manualHtml: _manualHtml,
      license: .agpl3,
      showGitHubReleasesLink: true,
      changelogFilename: 'CHANGELOG.md',
      manualHtmlWidgets: const {
        'copy-prompt': Icon(Icons.text_rotate_vertical),
        'generate': Icon(Icons.play_arrow),
        'cancel': Icon(Icons.cancel),
        'delete': Icon(Icons.delete_forever),
        'favorite': Icon(Icons.favorite_border),
        'menu': Icon(Icons.menu),
      },
      libraries: [
        .flutter('chewie', .mit),
        .flutter('collection', .bsd3),
        .flutter('file_saver', .bsd3),
        .flutter('flutter_archive', .bsd3),
        .flutter('flutter_background', .mit),
        .flutter('flutter_file_dialog', .bsd3),
        .flutter('flutter_form_builder', .mit),
        .flutter('flutter_image_compress', .mit),
        .flutter('flutter_reorderable_grid_view', .bsd3),
        .flutter('flutter_riverpod', .mit),
        .flutter('freezed', .mit),
        .flutter('freezed_annotation', .mit),
        .flutter('json_annotation', .bsd3),
        .flutter('dio', .mit),
        .flutter('hashlib', .bsd3),
        .flutter('image', .mit),
        .flutter('image_cropper', .bsd3),
        .flutter('image_picker', .bsd3),
        .flutter('intl', .mit),
        .flutter('material_ui', .bsd3),
        .flutter('mime', .bsd3),
        .flutter('path', .bsd3),
        .flutter('path_provider', .bsd3),
        .flutter('share_plus', .bsd3),
        .flutter('swipe_image_gallery', .mit),
        .flutter('uuid', .mit),
        .flutter('video_player', .bsd3),
        .flutter('wakelock_plus', .bsd3),
        .flutter('web_socket_channel', .bsd3),

        .foss(name: 'mega_form', url: 'https://github.com/z80maniac/mega_form', license: .gpl3),
        .foss(name: 'pad5', url: 'https://github.com/z80maniac/pad5', license: .gpl3),
        .foss(name: 'typed_prefs', url: 'https://github.com/z80maniac/typed_prefs', license: .gpl3),

        .flutter('analysis_server_plugin', .bsd3),
        .flutter('build_runner', .bsd3),
        .flutter('flutter_lints', .bsd3),
        .flutter('json_serializable', .bsd3),
        .flutter('riverpod_generator', .mit),

        .flutter('dot_shorthand', .mit),
        .flutter('riverpod_lint', .mit),
      ],
      assets: const [],
    )),
  );
}
