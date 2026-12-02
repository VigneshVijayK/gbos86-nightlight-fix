# gbOS86 Night Light / reading mode fix for Intel i915

Fixes glitchy Night Light and crashes on **Aluminium OS (Googlebook OS / gbOS86)**
with Intel i915 graphics.

## The problem

Night Light (and reading mode / color temperature adjustment) appears glitchy
and sometimes crashes. SELinux is **Permissive** on this build, so SELinux is
not the cause.

## Root cause

On i915, the hardware color pipeline is **Bypass-only**. The gbOS86 kernel patch
`i915_color_pipeline.sh` adds a Bypass-only `COLOR_PIPELINE` property to every
i915 plane so that Google's drm_hwcomposer doesn't reject them. But Google's
vendor build.prop sets:

```
vendor.hwc.drm.enable_color_pipeline=true
vendor.hwc.drm.force_color_mode=13          # DISPLAY_BT2020
```

When `enable_color_pipeline=true`, drm_hwcomposer enables the DRM
`COLOR_PIPELINE` client cap and tries to use hardware color management for
transforms such as Night Light. Since the pipeline is Bypass-only, it can't
actually transform anything, so the HWC fails:

```
drmhwc: Failed to set drm master 13
drmhwc: Failed to commit pset ret=-22 errno=22 (Invalid argument)
drmhwc: Failed to clean-up active composition
```

This causes the glitches and crashes. Additionally, `force_color_mode=13`
forces `DISPLAY_BT2020` on an sRGB panel, causing color distortion.

The gbOS86 docs confirm: *"Night Light is supported on the tested i915
client-composition path."* — meaning it works when SurfaceFlinger/RenderEngine
GPU-composes the frame and applies the transform during GPU composition, upstream
of KMS. This requires **client composition**, not hardware overlay composition.

## The fix

The module's `post-fs-data.sh` (which runs before SurfaceFlinger starts) sets:

```
setprop vendor.hwc.drm.enable_color_pipeline false
setprop vendor.hwc.drm.force_color_mode ""
```

This forces client composition, where SurfaceFlinger/RenderEngine applies the
Night Light transform during GPU composition — the path the gbOS86 docs confirm
works on i915. It also drops the forced `DISPLAY_BT2020` (13) color mode, letting
the system use SRGB.

### v2.0: tint over fullscreen video

With v1.0 the tint was visible on the desktop/status bar but disappeared over
fullscreen video. Investigation showed why:

* Paused/windowed video -> all layers `CLIENT`, one AB24 (RGB) plane. Tinted.
* Playing fullscreen video -> Chrome's video layer went `DEVICE` on a separate
  NV12 overlay plane (BT.709, limited range) plus an AB24 layer. The CRTC CTM
  still carried the Night Light matrix, but that YUV overlay path did not pick
  up the tint, so only the video lost it.

drm_hwcomposer decides whether overlay planes may be used from the read-only
property `ro.vendor.hwc.use_overlay_planes` (default `1`). v2.0 uses KernelSU's
`resetprop` to set it to `0`, which removes the overlay planes from HWC's usable
plane set. Fullscreen video is then composited into the same RGB client target
as the status bar and menu bar, so it receives the Night Light tint too.

Trade-off: video is now composited by the GPU rather than scanned out directly,
which costs some power/performance. There is no kernel-side fix available for
the NV12 overlay path on this build.

## Install (KernelSU)

Requires KernelSU (or a compatible root) on the host.

1. Download `gbos86-nightlight-fix-v1.0.zip` from
   [Releases](../../releases) and install it with the KernelSU app
   (Modules → Install from storage), **or**:

   ```sh
   git clone https://github.com/VigneshVijayK/gbos86-nightlight-fix
   cd gbos86-nightlight-fix
   ./install.sh         # needs adb + root on the host
   ```

2. Reboot once so KernelSU runs `post-fs-data.sh` before SurfaceFlinger starts.

### Uninstall

Remove the module in the KernelSU app and reboot. Display returns to the broken
state; nothing else is modified.

## Compatibility

* Tested on: Infinix INBOOK X3 Slim (XL422), Intel i915, Aluminium OS (gbOS86)
  kernel `6.18.21-gbos-whl #64`.
* Harmless on non-i915 devices: the properties are safe to set on any device.
* On kernels where the i915 color pipeline is not Bypass-only (e.g., xe), this
  module may not be needed.

## License

MIT — see [LICENSE](LICENSE).
