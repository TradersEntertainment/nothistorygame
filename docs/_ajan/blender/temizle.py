# temizle.oidn(yol): doğrusal .exr'yi Blender'ın Denoise düğümüyle (OIDN) yerinde temizler
import bpy, os
def oidn(yol):
    s2 = bpy.data.scenes.new("t"); g = bpy.data.node_groups.new("c", "CompositorNodeTree"); g.interface.new_socket("Image", in_out='OUTPUT', socket_type='NodeSocketColor')
    im = bpy.data.images.load(yol, check_existing=False); im.colorspace_settings.name = 'Linear Rec.709'
    n = g.nodes.new("CompositorNodeImage"); n.image = im; d = g.nodes.new("CompositorNodeDenoise"); q = g.nodes.new("NodeGroupOutput")
    g.links.new(n.outputs["Image"], d.inputs["Image"]); g.links.new(d.outputs[0], q.inputs[0]); s2.compositing_node_group = g
    s2.render.engine = 'CYCLES'; s2.cycles.samples = 1; s2.render.compositor_device = 'CPU'; s2.render.resolution_x, s2.render.resolution_y = im.size; s2.render.resolution_percentage = 100; s2.render.use_compositing = True
    k = bpy.data.objects.new("k", bpy.data.cameras.new("k")); s2.collection.objects.link(k); s2.camera = k; st = s2.render.image_settings
    if hasattr(st, "media_type"): st.media_type = 'IMAGE'
    st.file_format = 'OPEN_EXR'; st.color_depth = '32'; st.color_mode = 'RGB'; st.exr_codec = 'ZIP'; s2.render.filepath = yol+".t.exr"
    bpy.ops.render.render(write_still=True, scene=s2.name); os.replace(yol+".t.exr", yol); bpy.data.scenes.remove(s2); bpy.data.images.remove(im)

def doldur(a, dolu):
    """a: (h, w, k) atlas, dolu: (h, w) bool. Boş dokuları en yakın dolu komşuların ortalamasıyla doldurur (küçült-büyüt): mip'lerde koyu dikiş çizgisi kalmaz"""
    import numpy as np
    if dolu.all() or not dolu.any(): return a
    w = dolu.astype(np.float32); K = [(a*w[:, :, None], w)]
    while K[-1][1].shape[0] > 1:
        c, m = K[-1]; h, g = m.shape; c = c.reshape(h//2, 2, g//2, 2, -1).sum((1, 3)); m = m.reshape(h//2, 2, g//2, 2).sum((1, 3)); q = np.maximum(m, 1e-6); d = np.minimum(m, 1.); K.append((c/q[:, :, None]*d[:, :, None], d))
    r = K[-1][0]/np.maximum(K[-1][1], 1e-6)[:, :, None]
    for c, m in K[-2::-1]: r = r.repeat(2, 0).repeat(2, 1); r = c+r*(1-m)[:, :, None]
    return np.where(dolu[:, :, None], a, r)
