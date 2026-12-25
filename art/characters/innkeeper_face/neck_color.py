"""Match the painted neck to the atlas while keeping shared skinning vertices."""

import numpy as np


def refine(face):
    mesh = face.data
    # glTF uses COLOR_0 on both surfaces. Store it per corner so the atlas
    # does not multiply the face pigment a second time on the shared rim.
    count = len(mesh.vertices)
    pigment = mesh.color_attributes["Pigment"]
    colors = np.empty((count, 4), dtype="f")
    pigment.data.foreach_get("color", colors.ravel())
    rim = {
        a.index
        for a in mesh.vertices
        if mesh.attributes["Neck seam"].data[a.index].value == 1
    }
    atlas = mesh.materials[1]
    image = next(n.image for n in atlas.node_tree.nodes if n.type == "TEX_IMAGE")
    width, height = image.size
    pixels = np.empty((height, width, 4), dtype="f")
    image.pixels.foreach_get(pixels.ravel())
    uv = mesh.uv_layers.active.data
    # Match in the same display space as the compatibility renderer.
    samples = {}
    corners = np.ones((len(mesh.loops), 4), dtype="f")
    for p in mesh.polygons:
        if p.material_index != 1:
            continue
        for j in p.loop_indices:
            i = mesh.loops[j].vertex_index
            if i not in rim:
                continue
            u, v = uv[j].uv
            x, y = round(u * width - 0.5), round(v * height - 0.5)
            tex = pixels[max(0, y - 1) : y + 2, max(0, x - 1) : x + 2, :3].mean(
                axis=(0, 1)
            )
            samples.setdefault(i, []).append((j, tex))
    for i, group in samples.items():
        target = np.minimum(
            colors[i, :3] * 0.98, np.mean([rgb for _, rgb in group], axis=0)
        )
        colors[i, :3] = target
        for j, rgb in group:
            corners[j, :3] = np.clip(target / np.maximum(rgb, 0.01), 0.55, 1.0)
    for p in mesh.polygons:
        if p.material_index == 0:
            corners[p.loop_start : p.loop_start + p.loop_total] = colors[
                list(p.vertices)
            ]
    mesh.color_attributes.remove(pigment)
    layer = mesh.color_attributes.new(
        name="Pigment", type="FLOAT_COLOR", domain="CORNER"
    )
    layer.data.foreach_set("color", corners.ravel())
    mesh.color_attributes.active_color = layer
    mesh.color_attributes.render_color_index = mesh.color_attributes.find("Pigment")
    for n in atlas.node_tree.nodes:
        if n.type == "VERTEX_COLOR":
            n.layer_name = "Pigment"
    mesh.update()
