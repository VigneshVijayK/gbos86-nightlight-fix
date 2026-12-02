#!/system/bin/sh
# post-fs-data: runs before SurfaceFlinger and drm_hwcomposer start.
#
# 1) On i915 the hardware color pipeline is Bypass-only (gbOS86 patch
#    i915_color_pipeline.sh). Enabling it makes drm_hwcomposer try to use
#    hardware color management for Night Light, which fails
#    ("Failed to set drm master 13") and causes glitches/crashes.
# 2) force_color_mode=13 forces DISPLAY_BT2020 on an sRGB panel -> distortion.
# 3) drm_hwcomposer puts fullscreen video on a separate NV12 overlay plane.
#    On this i915 stack the Night Light CTM is not applied to that YUV plane,
#    so the video loses the tint while the client-composited UI stays tinted.
#    Disabling overlay planes makes HWC composite the video into the same
#    client target as the UI, where the Night Light transform is applied.
#
# Note: ro.vendor.hwc.use_overlay_planes cannot be changed with setprop;
# KernelSU's resetprop must be used. It is read live by drm_hwcomposer.

setprop vendor.hwc.drm.enable_color_pipeline false
setprop vendor.hwc.drm.force_color_mode ""

RESETPROP=/data/adb/ksu/bin/resetprop
[ -x "$RESETPROP" ] || RESETPROP=$(command -v resetprop 2>/dev/null)
if [ -n "$RESETPROP" ]; then
    "$RESETPROP" ro.vendor.hwc.use_overlay_planes 0
fi
