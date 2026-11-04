F1c hero cutout rig. parts/ (PNG, native 2x px), rig.json, build_rig.py (face swaps + rig.json), render_preview.py (PIL assembler -> preview/).
Body = ONE fixed texture (blank generated body + face features transplanted from neutral F1c body + bite shrunk 0.6x and moved to the top-right rim). Swaps cover only eye/mouth boxes.
v2 (Oct 31 9:2x PM): rig.json has sets.walk (3/4 right, parts/walk34) and sets.idle (front, parts/idle_front), one body texture per set. fixbody.py relocates the bite (>=12% gap). v1 kept in _v1/.
v3 (9:3x PM): polish.py applies Critic v2 fixes after build_rig.py; v2 kept in _v2/.
v5 (10:25 PM Oct 31): bodies = Spud's Photoshop exports (photoshop/returned/), applied last in polish.py. Graft version in _v4_graft/.
v5b (10:30 PM): idle right brow added (mirrored from left).
