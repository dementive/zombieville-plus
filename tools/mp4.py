"""Frames -> video, using Blender's encoder:  sh tools/bl.sh mp4 out.mp4 FPS frame_folder"""
import bpy, sys
from pathlib import Path
out, fps, folder = sys.argv[sys.argv.index("--") + 1:]
out = str(Path(out).resolve()); files = sorted(Path(folder).resolve().glob("*.png"))
sc = bpy.context.scene
ed = sc.sequence_editor_create()
st = ed.strips.new_image("clip", str(files[0]), 1, 1)
for f in files[1:]:
    st.elements.append(f.name)
w, h = st.elements[0].orig_width, st.elements[0].orig_height
if not w:
    im = bpy.data.images.load(str(files[0])); w, h = im.size
r = sc.render
r.resolution_x, r.resolution_y, r.resolution_percentage = w // 2 * 2, h // 2 * 2, 100
r.fps = int(fps); sc.frame_start, sc.frame_end = 1, len(files)
sc.view_settings.view_transform = "Standard"
if hasattr(r.image_settings, "media_type"):
    r.image_settings.media_type = "VIDEO"
r.image_settings.file_format = "FFMPEG"
r.ffmpeg.format, r.ffmpeg.codec, r.ffmpeg.constant_rate_factor = "MPEG4", "H264", "HIGH"
r.use_file_extension = False; r.filepath = out
bpy.ops.render.render(animation=True)
print("VIDEO", out, len(files), "frames")
