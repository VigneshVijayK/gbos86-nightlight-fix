#!/system/bin/sh
# post-fs-data: runs before SurfaceFlinger starts.
# On i915 the hardware color pipeline is Bypass-only (see i915_color_pipeline.sh),
# so enabling it makes drm_hwcomposer try to use hardware color management for
# Night Light transforms, which fails ("Failed to set drm master 13") and causes
# glitches/crashes. Force client composition instead, where SurfaceFlinger/
# RenderEngine applies the transform during GPU composition.
# Also drop the forced BT2020 color mode: this is an sRGB panel and forcing
# DISPLAY_BT2020 (13) causes color distortion.
setprop vendor.hwc.drm.enable_color_pipeline false
setprop vendor.hwc.drm.force_color_mode ""
