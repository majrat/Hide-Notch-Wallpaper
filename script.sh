#!/bin/zsh
set -euo pipefail

if [ "$#" -eq 0 ] || [ -z "${1:-}" ]; then
  echo "No image selected."
  exit 1
fi

SRC="$1"
OUT_DIR="$HOME/Pictures/Notchless Wallpapers"
mkdir -p "$OUT_DIR"

STYLE=$(/usr/bin/osascript <<'ASEOF'
tell current application
	activate
	set chosen to choose from list {"Original (No Tint)", "Catppuccin Latte - Soft Pastel Wash", "Catppuccin Latte - Duotone Grade", "Catppuccin Latte - Full Palette Grade"} with title "Hide Notch Wallpaper" with prompt "Choose wallpaper style:" default items {"Catppuccin Latte - Soft Pastel Wash"}
	if chosen is false then return "CANCEL"
	return item 1 of chosen
end tell
ASEOF
)

if [ "$STYLE" = "CANCEL" ]; then
  echo "Canceled."
  exit 0
fi

/usr/bin/osascript -l JavaScript - "$SRC" "$OUT_DIR" "$STYLE" <<'JXAEOF'
ObjC.import("Foundation");
ObjC.import("AppKit");
ObjC.import("Quartz");
ObjC.import("CoreGraphics");

function run(argv) {
  var src = ObjC.unwrap(argv[0]);
  var outDir = ObjC.unwrap(argv[1]);
  var style = ObjC.unwrap(argv[2]);

  // 1. Detect notched display (fallback to 16" MBP default if none detected)
  var screens = $.NSScreen.screens.js;
  var targetScreen = null;
  for (var i = 0; i < screens.length; i++) {
    if (screens[i].safeAreaInsets.top > 0) {
      targetScreen = screens[i];
      break;
    }
  }
  if (!targetScreen) targetScreen = $.NSScreen.mainScreen;

  var wPt = 1710.0, hPt = 1112.0, scale = 2.0, safeTop = 37.5;
  if (targetScreen) {
    var f = targetScreen.frame;
    var s = targetScreen.backingScaleFactor;
    var top = targetScreen.safeAreaInsets.top;
    if (top > 0) {
      wPt = f.size.width;
      hPt = f.size.height;
      scale = s;
      safeTop = top;
    }
  }

  var targetW = Math.round(wPt * scale);
  var targetH = Math.round(hPt * scale);
  // Add 1pt (2px at 2x) to cover the 1px menu bar bottom edge cleanly
  var barH = Math.ceil(safeTop * scale) + Math.round(1.0 * scale);
  var innerH = targetH - barH;
  // Match macOS continuous squircle window corner curve (~20pt radius, p=2.4)
  var radius = Math.round(20.0 * scale);

  // 2. Load source image (with /usr/bin/sips PNG fallback for exotic formats)
  var tmpPng = null;
  var ciImg = $.CIImage.imageWithContentsOfURL($.NSURL.fileURLWithPath(src));
  if (!ciImg) {
    tmpPng = "/tmp/notchless_fallback_" + ObjC.unwrap($.NSUUID.UUID.UUIDString) + ".png";
    var task = $.NSTask.alloc.init;
    task.launchPath = "/usr/bin/sips";
    task.arguments = $(["-s", "format", "png", src, "--out", tmpPng]);
    task.standardOutput = $.NSFileHandle.fileHandleWithNullDevice;
    task.standardError = $.NSFileHandle.fileHandleWithNullDevice;
    task.launch;
    task.waitUntilExit;
    ciImg = $.CIImage.imageWithContentsOfURL($.NSURL.fileURLWithPath(tmpPng));
  }

  try {
    if (!ciImg) throw new Error("Unable to open image: " + src);

    var props = ciImg.properties;
    if (props) {
      var orient = props.objectForKey("Orientation");
      if (orient) {
        ciImg = ciImg.imageByApplyingCGOrientation(ObjC.unwrap(orient));
      }
    }

    var ext = ciImg.extent;
    if (ext.origin.x !== 0 || ext.origin.y !== 0) {
      ciImg = ciImg.imageByApplyingTransform($.CGAffineTransformMakeTranslation(-ext.origin.x, -ext.origin.y));
      ext = ciImg.extent;
    }

    // 3. Lanczos cover-fit to (targetW, innerH)
    var scaleFit = Math.max(targetW / ext.size.width, innerH / ext.size.height);
    var lanczos = $.CIFilter.filterWithName("CILanczosScaleTransform");
    lanczos.setValueForKey(ciImg, "inputImage");
    lanczos.setValueForKey(scaleFit, "inputScale");
    lanczos.setValueForKey(1.0, "inputAspectRatio");
    var scaled = lanczos.outputImage;
    var sExt = scaled.extent;
    var cropX = (sExt.size.width - targetW) * 0.5;
    var cropY = (sExt.size.height - innerH) * 0.5;
    var fitted = scaled.imageByCroppingToRect($.CGRectMake(cropX, cropY, targetW, innerH));
    fitted = fitted.imageByApplyingTransform($.CGAffineTransformMakeTranslation(-cropX, -cropY));

    var srgb = $.CGColorSpaceCreateWithName($.kCGColorSpaceSRGB);
    var ctxOpts = $.NSDictionary.dictionaryWithObjectForKey(srgb, $.kCIContextWorkingColorSpace);
    var ciCtx = $.CIContext.contextWithOptions(ctxOpts);
    if (typeof ciCtx.PNGRepresentationOfImageFormatColorSpaceOptions !== "function") {
      ciCtx = $.CIContext.context;
    }

    function makeBitmapRep(w, h) {
      return $.NSBitmapImageRep.alloc.initWithBitmapDataPlanesPixelsWidePixelsHighBitsPerSampleSamplesPerPixelHasAlphaIsPlanarColorSpaceNameBytesPerRowBitsPerPixel(
        null, w, h, 8, 4, true, false, $.NSDeviceRGBColorSpace, w * 4, 32
      );
    }

    function ciFromBitmapRep(rep) {
      var srgbRep = rep.bitmapImageRepByRetaggingWithColorSpace($.NSColorSpace.sRGBColorSpace);
      return $.CIImage.alloc.initWithBitmapImageRep(srgbRep);
    }

    function mulBrightness(img, factor) {
      var m = $.CIFilter.filterWithName("CIColorMatrix");
      m.setValueForKey(img, "inputImage");
      m.setValueForKey($.CIVector.vectorWithXYZW(factor, 0, 0, 0), "inputRVector");
      m.setValueForKey($.CIVector.vectorWithXYZW(0, factor, 0, 0), "inputGVector");
      m.setValueForKey($.CIVector.vectorWithXYZW(0, 0, factor, 0), "inputBVector");
      m.setValueForKey($.CIVector.vectorWithXYZW(0, 0, 0, 1), "inputAVector");
      var cl = $.CIFilter.filterWithName("CIColorClamp");
      cl.setValueForKey(m.outputImage, "inputImage");
      cl.setValueForKey($.CIVector.vectorWithXYZW(0, 0, 0, 0), "inputMinComponents");
      cl.setValueForKey($.CIVector.vectorWithXYZW(1, 1, 1, 1), "inputMaxComponents");
      return cl.outputImage;
    }

    // 4. Optional Catppuccin Latte color grade
    var suffix = "";
    if (style.indexOf("Soft Pastel Wash") !== -1) {
      suffix = "_latte_wash";
      var bright = mulBrightness(fitted, 1.06);
      var cc = $.CIFilter.filterWithName("CIColorControls");
      cc.setValueForKey(bright, "inputImage");
      cc.setValueForKey(0.75, "inputSaturation");
      cc.setValueForKey(0.88, "inputContrast");
      cc.setValueForKey(0.0, "inputBrightness");
      var graded = cc.outputImage;

      var washColor = $.CIColor.colorWithRedGreenBlueAlpha(239 / 255, 241 / 255, 245 / 255, 1.0);
      var washImg = $.CIImage.imageWithColor(washColor).imageByCroppingToRect($.CGRectMake(0, 0, targetW, innerH));
      var mix = $.CIFilter.filterWithName("CIMix");
      mix.setValueForKey(washImg, "inputImage");
      mix.setValueForKey(graded, "inputBackgroundImage");
      mix.setValueForKey(0.22, "inputAmount");
      fitted = mix.outputImage.imageByCroppingToRect($.CGRectMake(0, 0, targetW, innerH));

    } else if (style.indexOf("Duotone Grade") !== -1) {
      suffix = "_latte_duotone";
      var mono = $.CIFilter.filterWithName("CIColorMatrix");
      mono.setValueForKey(fitted, "inputImage");
      var lumaVec = $.CIVector.vectorWithXYZW(0.299, 0.587, 0.114, 0.0);
      mono.setValueForKey(lumaVec, "inputRVector");
      mono.setValueForKey(lumaVec, "inputGVector");
      mono.setValueForKey(lumaVec, "inputBVector");
      mono.setValueForKey($.CIVector.vectorWithXYZW(0, 0, 0, 1), "inputAVector");
      var gray = mono.outputImage;

      var proxyScale = Math.min(1.0, 512.0 / Math.max(targetW, innerH));
      var pScaleF = $.CIFilter.filterWithName("CILanczosScaleTransform");
      pScaleF.setValueForKey(gray, "inputImage");
      pScaleF.setValueForKey(proxyScale, "inputScale");
      pScaleF.setValueForKey(1.0, "inputAspectRatio");
      var proxy = pScaleF.outputImage;

      var histFilter = $.CIFilter.filterWithName("CIAreaHistogram");
      histFilter.setValueForKey(proxy, "inputImage");
      histFilter.setValueForKey($.CIVector.vectorWithCGRect(proxy.extent), "inputExtent");
      histFilter.setValueForKey(256, "inputCount");
      histFilter.setValueForKey(1.0, "inputScale");
      var histData = ciCtx.PNGRepresentationOfImageFormatColorSpaceOptions(
        histFilter.outputImage, $.kCIFormatRGBA8, srgb, $.NSDictionary.dictionary
      );
      var histRep = $.NSBitmapImageRep.imageRepWithData(histData);

      var counts = [];
      var total = 0;
      for (var b = 0; b < 256; b++) {
        var val = histRep.colorAtXY(b, 0).redComponent;
        counts.push(val);
        total += val;
      }
      var lowBin = 0, highBin = 255;
      if (total > 0) {
        var cutoff = total * 0.01;
        var acc = 0;
        for (var b = 0; b < 256; b++) {
          acc += counts[b];
          if (acc >= cutoff) { lowBin = b; break; }
        }
        acc = 0;
        for (var b = 255; b >= 0; b--) {
          acc += counts[b];
          if (acc >= cutoff) { highBin = b; break; }
        }
      }
      if (highBin > lowBin) {
        var lo = lowBin / 255.0;
        var hi = highBin / 255.0;
        var span = hi - lo;
        var stretch = $.CIFilter.filterWithName("CIColorMatrix");
        stretch.setValueForKey(gray, "inputImage");
        stretch.setValueForKey($.CIVector.vectorWithXYZW(1.0 / span, 0, 0, 0), "inputRVector");
        stretch.setValueForKey($.CIVector.vectorWithXYZW(0, 1.0 / span, 0, 0), "inputGVector");
        stretch.setValueForKey($.CIVector.vectorWithXYZW(0, 0, 1.0 / span, 0), "inputBVector");
        stretch.setValueForKey($.CIVector.vectorWithXYZW(-lo / span, -lo / span, -lo / span, 0), "inputBiasVector");
        var clamp = $.CIFilter.filterWithName("CIColorClamp");
        clamp.setValueForKey(stretch.outputImage, "inputImage");
        clamp.setValueForKey($.CIVector.vectorWithXYZW(0, 0, 0, 0), "inputMinComponents");
        clamp.setValueForKey($.CIVector.vectorWithXYZW(1, 1, 1, 1), "inputMaxComponents");
        gray = clamp.outputImage;
      }

      var gradRep = makeBitmapRep(256, 1);
      var c0 = [0x4c, 0x4f, 0x69], c1 = [0x72, 0x87, 0xfd], c2 = [0xef, 0xf1, 0xf5];
      for (var x = 0; x < 256; x++) {
        var r, g, bVal, t;
        if (x <= 135) {
          t = x / 135.0;
          r = c0[0] + (c1[0] - c0[0]) * t;
          g = c0[1] + (c1[1] - c0[1]) * t;
          bVal = c0[2] + (c1[2] - c0[2]) * t;
        } else {
          t = (x - 135) / (255.0 - 135.0);
          r = c1[0] + (c2[0] - c1[0]) * t;
          g = c1[1] + (c2[1] - c1[1]) * t;
          bVal = c1[2] + (c2[2] - c1[2]) * t;
        }
        gradRep.setColorAtXY(
          $.NSColor.colorWithDeviceRedGreenBlueAlpha(r / 255.0, g / 255.0, bVal / 255.0, 1.0),
          x, 0
        );
      }
      var gradImg = ciFromBitmapRep(gradRep);
      var cmap = $.CIFilter.filterWithName("CIColorMap");
      cmap.setValueForKey(gray, "inputImage");
      cmap.setValueForKey(gradImg, "inputGradientImage");
      fitted = cmap.outputImage.imageByCroppingToRect($.CGRectMake(0, 0, targetW, innerH));

    } else if (style.indexOf("Full Palette Grade") !== -1) {
      suffix = "_latte_palette";
      var preBright = mulBrightness(fitted, 1.06);
      var preFilter = $.CIFilter.filterWithName("CIColorControls");
      preFilter.setValueForKey(preBright, "inputImage");
      preFilter.setValueForKey(1.0, "inputSaturation");
      preFilter.setValueForKey(0.90, "inputContrast");
      preFilter.setValueForKey(0.0, "inputBrightness");
      var pre = preFilter.outputImage;

      var latteHex = [
        "dc8a78", "dd7878", "ea76cb", "8839ef", "d20f39", "e64553", "fe640b", "df8e1d",
        "40a02b", "179299", "04a5e5", "209fb5", "1e66f5", "7287fd", "4c4f69", "5c5f77",
        "6c6f85", "7c7f93", "8c8fa1", "9ca0b0", "acb0be", "bcc0cc", "ccd0da", "dce0e8",
        "e6e9ef", "eff1f5"
      ];
      var palRep = makeBitmapRep(latteHex.length, 1);
      for (var pIdx = 0; pIdx < latteHex.length; pIdx++) {
        var hx = latteHex[pIdx];
        palRep.setColorAtXY(
          $.NSColor.colorWithDeviceRedGreenBlueAlpha(
            parseInt(hx.slice(0, 2), 16) / 255.0,
            parseInt(hx.slice(2, 4), 16) / 255.0,
            parseInt(hx.slice(4, 6), 16) / 255.0,
            1.0
          ),
          pIdx, 0
        );
      }
      var palImg = ciFromBitmapRep(palRep);

      var dither = $.CIFilter.filterWithName("CIDither");
      dither.setValueForKey(pre, "inputImage");
      dither.setValueForKey(0.06, "inputIntensity");

      var palettize = $.CIFilter.filterWithName("CIPalettize");
      palettize.setValueForKey(dither.outputImage, "inputImage");
      palettize.setValueForKey(palImg, "inputPaletteImage");
      palettize.setValueForKey(true, "inputPerceptual");
      var quant = palettize.outputImage;

      var mixPal = $.CIFilter.filterWithName("CIMix");
      mixPal.setValueForKey(quant, "inputImage");
      mixPal.setValueForKey(pre, "inputBackgroundImage");
      mixPal.setValueForKey(0.65, "inputAmount");
      fitted = mixPal.outputImage.imageByCroppingToRect($.CGRectMake(0, 0, targetW, innerH));
    }

    // 5. 4x supersampled anti-aliased continuous squircle corner mask (p=2.4)
    var ss = 4;
    var sz = radius * ss;
    var pExp = 2.4;
    var rp = Math.pow(sz, pExp);

    var tlRep = makeBitmapRep(sz, sz);
    var gCtx = $.NSGraphicsContext.graphicsContextWithBitmapImageRep(tlRep);
    $.NSGraphicsContext.saveGraphicsState;
    $.NSGraphicsContext.setCurrentContext(gCtx);
    $.NSColor.colorWithDeviceRedGreenBlueAlpha(0, 0, 0, 1).setFill;
    $.NSRectFill($.NSMakeRect(0, 0, sz, sz));
    $.NSColor.colorWithDeviceRedGreenBlueAlpha(1, 1, 1, 1).setFill;
    for (var y = 0; y < sz; y++) {
      var dyP = Math.pow(sz - 0.5 - y, pExp);
      if (dyP <= rp) {
        var maxDx = Math.pow(rp - dyP, 1.0 / pExp);
        var xStart = Math.max(0, Math.ceil(sz - 0.5 - maxDx));
        if (xStart < sz) {
          $.NSRectFill($.NSMakeRect(xStart, y, sz - xStart, 1));
        }
      }
    }
    $.NSGraphicsContext.restoreGraphicsState;

    var tlCI = ciFromBitmapRep(tlRep);
    var down = $.CIFilter.filterWithName("CILanczosScaleTransform");
    down.setValueForKey(tlCI, "inputImage");
    down.setValueForKey(1.0 / ss, "inputScale");
    down.setValueForKey(1.0, "inputAspectRatio");
    var blCorner = down.outputImage.imageByCroppingToRect($.CGRectMake(0, 0, radius, radius));

    var whiteBg = $.CIImage.imageWithColor($.CIColor.whiteColor).imageByCroppingToRect($.CGRectMake(0, 0, targetW, innerH));
    var brCorner = blCorner.imageByApplyingTransform($.CGAffineTransformMake(-1, 0, 0, 1, targetW, 0));
    var tlTopCorner = blCorner.imageByApplyingTransform($.CGAffineTransformMake(1, 0, 0, -1, 0, innerH));
    var trTopCorner = blCorner.imageByApplyingTransform($.CGAffineTransformMake(-1, 0, 0, -1, targetW, innerH));

    var mask = whiteBg;
    [blCorner, brCorner, tlTopCorner, trTopCorner].forEach(function(c) {
      var comp = $.CIFilter.filterWithName("CISourceOverCompositing");
      comp.setValueForKey(c, "inputImage");
      comp.setValueForKey(mask, "inputBackgroundImage");
      mask = comp.outputImage;
    });
    mask = mask.imageByCroppingToRect($.CGRectMake(0, 0, targetW, innerH));

    var blackInner = $.CIImage.imageWithColor($.CIColor.blackColor).imageByCroppingToRect($.CGRectMake(0, 0, targetW, innerH));
    var blendMask = $.CIFilter.filterWithName("CIBlendWithMask");
    blendMask.setValueForKey(fitted, "inputImage");
    blendMask.setValueForKey(blackInner, "inputBackgroundImage");
    blendMask.setValueForKey(mask, "inputMaskImage");
    var maskedInner = blendMask.outputImage;

    var fullBlack = $.CIImage.imageWithColor($.CIColor.blackColor).imageByCroppingToRect($.CGRectMake(0, 0, targetW, targetH));
    var finalComp = $.CIFilter.filterWithName("CISourceOverCompositing");
    finalComp.setValueForKey(maskedInner, "inputImage");
    finalComp.setValueForKey(fullBlack, "inputBackgroundImage");
    var outCI = finalComp.outputImage.imageByCroppingToRect($.CGRectMake(0, 0, targetW, targetH));

    // 6. Save PNG
    var pngData = ciCtx.PNGRepresentationOfImageFormatColorSpaceOptions(
      outCI, $.kCIFormatRGBA8, srgb, $.NSDictionary.dictionary
    );
    var base = ObjC.unwrap($.NSString.stringWithString(src).lastPathComponent.stringByDeletingPathExtension);
    var outName = base + suffix + "_notchless.png";
    var outPath = outDir + "/" + outName;
    pngData.writeToFileAtomically(outPath, true);

    // 7. Apply desktop wallpaper on notched display(s)
    var outURL = $.NSURL.fileURLWithPath(outPath);
    var ws = $.NSWorkspace.sharedWorkspace;
    var opts = $.NSMutableDictionary.dictionary;
    opts.setObjectForKey($(3), $.NSWorkspaceDesktopImageScalingKey);
    opts.setObjectForKey($(true), $.NSWorkspaceDesktopImageAllowClippingKey);
    var setAny = false;
    for (var i = 0; i < screens.length; i++) {
      if (screens[i].safeAreaInsets.top > 0) {
        ws.setDesktopImageURLForScreenOptionsError(outURL, screens[i], opts, null);
        setAny = true;
      }
    }
    if (!setAny && $.NSScreen.mainScreen) {
      ws.setDesktopImageURLForScreenOptionsError(outURL, $.NSScreen.mainScreen, opts, null);
    }

    return "Applied (" + style + ", " + targetW + "x" + targetH + ", " + barH + "px bar): " + outName;
  } finally {
    if (tmpPng) {
      $.NSFileManager.defaultManager.removeItemAtPathError(tmpPng, null);
    }
  }
}
JXAEOF
