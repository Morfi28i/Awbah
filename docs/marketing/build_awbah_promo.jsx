/*
 * AWBAH (أَوْبَة) — First App Launch Motion Promo Builder
 * Target: Adobe After Effects 2027 (ExtendScript ES3)
 * Output: docs/marketing/AWBAH_First_Launch.aep + 3 queued comps (16:9, 9:16, 1:1)
 *
 * Run inside After Effects 2027:
 *   File -> Scripts -> Run Script File... -> docs/marketing/build_awbah_promo.jsx
 * Or via osascript when AE 2027 is open:
 *   osascript -e 'tell application "Adobe After Effects 2027" to DoScriptFile (POSIX file "/tmp/awbah_build/docs/marketing/build_awbah_promo.jsx")'
 */

(function () {
    // -------------------------------------------------------------------------
    // 1. Resolve Repo Root Safely (handles Unicode path or /tmp/awbah_build)
    // -------------------------------------------------------------------------
    function resolveRepoRoot() {
        var candidates = [];
        try {
            var scriptFile = new File($.fileName);
            if (scriptFile && scriptFile.exists) {
                candidates.push(scriptFile.parent.parent.parent);
            }
        } catch (e1) {}
        candidates.push(new Folder("/tmp/awbah_build"));

        for (var i = 0; i < candidates.length; i++) {
            var f = candidates[i];
            if (f && f.exists) {
                var probe = new File(f.fsName + "/docs/phone-mockups/today.jpg");
                if (probe.exists) {
                    return f;
                }
            }
        }
        return null;
    }

    var REPO_ROOT = resolveRepoRoot();
    if (!REPO_ROOT) {
        alert("AWBAH Promo Builder: Could not locate repo root (missing docs/phone-mockups/today.jpg).");
        return;
    }

    var MARKETING_DIR = new Folder(REPO_ROOT.fsName + "/docs/marketing");
    if (!MARKETING_DIR.exists) {
        MARKETING_DIR.create();
    }
    var RENDERS_DIR = new Folder(MARKETING_DIR.fsName + "/renders");
    if (!RENDERS_DIR.exists) {
        RENDERS_DIR.create();
    }

    // -------------------------------------------------------------------------
    // 2. AWBAH Design Tokens (from lib/theme.dart)
    // -------------------------------------------------------------------------
    var PALETTE = {
        OLED_BG:     [0.000, 0.000, 0.000], // #000000
        CHARCOAL:    [0.212, 0.224, 0.275], // #363946
        SMOKY_SLATE: [0.412, 0.404, 0.451], // #696773
        SAGE_TEAL:   [0.506, 0.584, 0.584], // #819595
        SOFT_SAGE:   [0.682, 0.753, 0.753], // #AEC0C0
        CRYSTAL_RIM: [0.769, 0.839, 0.839], // #C4D6D6
        PEARL:       [0.949, 0.961, 0.961], // #F2F5F5
        SUBTEXT:     [0.612, 0.604, 0.651]  // #9C9AA6
    };

    var FPS = 30;

    // -------------------------------------------------------------------------
    // 3. Project & Helper Utilities (ES3 strict)
    // -------------------------------------------------------------------------
    app.beginUndoGroup("Build AWBAH First Launch Promo");

    if (app.project && app.project.numItems > 0) {
        app.project.close(CloseOptions.DO_NOT_SAVE_CHANGES);
    }
    var proj = app.project || app.newProject();
    if (!proj) {
        proj = app.newProject();
    }

    var fFootage = proj.items.addFolder("01_Assets");
    var fPrecomps = proj.items.addFolder("02_Precomps");
    var fMasters = proj.items.addFolder("03_Masters");

    function importAsset(relPath) {
        var fileObj = new File(REPO_ROOT.fsName + "/" + relPath);
        if (!fileObj.exists) {
            return null;
        }
        var io = new ImportOptions(fileObj);
        var item = proj.importFile(io);
        item.parentFolder = fFootage;
        return item;
    }

    var assets = {
        icon:     importAsset("assets/brand/icon.png"),
        today:    importAsset("docs/phone-mockups/today.jpg"),
        quran:    importAsset("docs/phone-mockups/quran.jpg"),
        mushaf:   importAsset("docs/phone-mockups/mushaf.jpg"),
        adhkar:   importAsset("docs/phone-mockups/adhkar.jpg"),
        qibla:    importAsset("docs/phone-mockups/qibla.jpg"),
        adhan:    importAsset("docs/phone-mockups/adhan.jpg"),
        widgets:  importAsset("docs/widgets.jpg"),
        cover:    importAsset("docs/cover-v2.jpg"),
        wHome:    importAsset("docs/watch/home.png"),
        wPrayers: importAsset("docs/watch/prayers.png"),
        wTasbih:  importAsset("docs/watch/tasbih.png"),
        basmala:  importAsset("android/app/src/main/res/raw/intro_basmala.mp3")
    };

    function pickAvailableFont(preferredList) {
        for (var i = 0; i < preferredList.length; i++) {
            try {
                if (app.fonts && app.fonts.getFontsByPostScriptName) {
                    var found = app.fonts.getFontsByPostScriptName(preferredList[i]);
                    if (found && found.length > 0) {
                        return preferredList[i];
                    }
                }
            } catch (e) {}
        }
        return preferredList[0];
    }

    var FONT_BOLD = pickAvailableFont(["ThmanyahSans-Bold", "ThmanyahSans", "HelveticaNeue-Bold", "Arial-BoldMT"]);
    var FONT_REG  = pickAvailableFont(["ThmanyahSans-Medium", "ThmanyahSans-Regular", "HelveticaNeue", "ArialMT"]);

    function setKeysEase(prop, times, vals, easeInInfluence, easeOutInfluence) {
        var inInf = easeInInfluence || 72;
        var outInf = easeOutInfluence || 38;
        for (var i = 0; i < times.length; i++) {
            prop.setValueAtTime(times[i], vals[i]);
        }
        for (var k = 1; k <= prop.numKeys; k++) {
            var dims = 1;
            var v = prop.keyValue(k);
            if (v instanceof Array) {
                dims = v.length;
            }
            var inArr = [];
            var outArr = [];
            for (var d = 0; d < dims; d++) {
                inArr.push(new KeyframeEase(0, inInf));
                outArr.push(new KeyframeEase(0, outInf));
            }
            prop.setTemporalEaseAtKey(k, inArr, outArr);
        }
    }

    function addTextLayer(comp, name, textStr, fontName, fontSize, tracking, colorRgb, pos, startT, endT, alignCenter) {
        var lyr = comp.layers.addText(textStr);
        lyr.name = name;
        lyr.startTime = startT;
        lyr.inPoint = startT;
        lyr.outPoint = endT;

        var docProp = lyr.property("ADBE Text Properties").property("ADBE Text Document");
        var doc = docProp.value;
        try { doc.font = fontName; } catch (eFont) {}
        doc.fontSize = fontSize;
        doc.fillColor = colorRgb;
        doc.tracking = tracking;
        doc.justification = alignCenter ? ParagraphJustification.CENTER_JUSTIFY : ParagraphJustification.LEFT_JUSTIFY;
        docProp.setValue(doc);

        var tr = lyr.property("ADBE Transform Group");
        tr.property("ADBE Position").setValue(pos);

        // Smooth fade + subtle rise in, fade out at end
        var op = tr.property("ADBE Opacity");
        var fadeIn = Math.min(0.55, (endT - startT) * 0.2);
        var fadeOut = Math.min(0.45, (endT - startT) * 0.15);
        setKeysEase(op, [startT, startT + fadeIn, endT - fadeOut, endT], [0, 100, 100, 0], 60, 40);

        var pProp = tr.property("ADBE Position");
        setKeysEase(pProp, [startT, startT + fadeIn], [[pos[0], pos[1] + 24], pos], 78, 25);

        return lyr;
    }

    function addGlassPill(comp, name, pos, size, startT, endT, accentGlow) {
        var shape = comp.layers.addShape();
        shape.name = name;
        shape.startTime = startT;
        shape.inPoint = startT;
        shape.outPoint = endT;

        var grp = shape.property("ADBE Root Vectors Group").addProperty("ADBE Vector Group");
        var contents = grp.property("ADBE Vectors Group");

        var rect = contents.addProperty("ADBE Vector Shape - Rect");
        rect.property("ADBE Vector Rect Size").setValue(size);
        rect.property("ADBE Vector Rect Roundness").setValue(Math.min(size[1] * 0.5, 28));

        var fill = contents.addProperty("ADBE Vector Graphic - Fill");
        fill.property("ADBE Vector Fill Color").setValue(accentGlow ? PALETTE.SAGE_TEAL : PALETTE.CHARCOAL);
        fill.property("ADBE Vector Fill Opacity").setValue(accentGlow ? 24 : 44);

        var stroke = contents.addProperty("ADBE Vector Graphic - Stroke");
        stroke.property("ADBE Vector Stroke Color").setValue(PALETTE.CRYSTAL_RIM);
        stroke.property("ADBE Vector Stroke Width").setValue(1.6);
        stroke.property("ADBE Vector Stroke Opacity").setValue(58);

        var tr = shape.property("ADBE Transform Group");
        tr.property("ADBE Position").setValue(pos);

        var op = tr.property("ADBE Opacity");
        var fade = Math.min(0.45, (endT - startT) * 0.2);
        setKeysEase(op, [startT, startT + fade, endT - fade, endT], [0, 100, 100, 0], 65, 35);

        return shape;
    }

    function addFootageLayer(comp, item, name, pos, scalePct, startT, endT) {
        if (!item) { return null; }
        var lyr = comp.layers.add(item);
        lyr.name = name;
        lyr.startTime = startT;
        lyr.inPoint = startT;
        lyr.outPoint = endT;
        var tr = lyr.property("ADBE Transform Group");
        tr.property("ADBE Position").setValue(pos);
        tr.property("ADBE Scale").setValue([scalePct, scalePct]);
        return lyr;
    }

    function addStarDot(comp, idx, x, y, r, baseOp) {
        var s = comp.layers.addShape();
        s.name = "Star_" + idx;
        var grp = s.property("ADBE Root Vectors Group").addProperty("ADBE Vector Group").property("ADBE Vectors Group");
        var ell = grp.addProperty("ADBE Vector Shape - Ellipse");
        ell.property("ADBE Vector Ellipse Size").setValue([r * 2, r * 2]);
        var fill = grp.addProperty("ADBE Vector Graphic - Fill");
        fill.property("ADBE Vector Fill Color").setValue(PALETTE.PEARL);
        s.property("ADBE Transform Group").property("ADBE Position").setValue([x, y]);
        var op = s.property("ADBE Transform Group").property("ADBE Opacity");
        op.setValue(baseOp);
        op.expression = baseOp + " + 22 * Math.sin(time * " + (0.9 + (idx % 5) * 0.35) + " + " + (idx * 1.3) + ")";
    }

    // -------------------------------------------------------------------------
    // 4. Shared Living Sky Background Precomp
    // -------------------------------------------------------------------------
    function buildLivingSkyPrecomp(w, h, dur, name) {
        var bgComp = proj.items.addComp(name, w, h, 1.0, dur, FPS);
        bgComp.parentFolder = fPrecomps;
        bgComp.bgColor = PALETTE.OLED_BG;

        // Pure OLED Solid
        var oled = bgComp.layers.addSolid(PALETTE.OLED_BG, "OLED_Black", w, h, 1.0, dur);
        oled.locked = true;

        // Subtle Sage-Teal Horizon Glow
        var glow = bgComp.layers.addShape();
        glow.name = "Sage_Horizon_Aura";
        var gGrp = glow.property("ADBE Root Vectors Group").addProperty("ADBE Vector Group").property("ADBE Vectors Group");
        var gEll = gGrp.addProperty("ADBE Vector Shape - Ellipse");
        var glowDia = Math.round(Math.max(w, h) * 0.72);
        gEll.property("ADBE Vector Ellipse Size").setValue([glowDia, glowDia]);
        var gFill = gGrp.addProperty("ADBE Vector Graphic - Fill");
        gFill.property("ADBE Vector Fill Color").setValue(PALETTE.SAGE_TEAL);
        gFill.property("ADBE Vector Fill Opacity").setValue(18);
        glow.property("ADBE Transform Group").property("ADBE Position").setValue([w * 0.5, h * 0.42]);
        glow.property("ADBE Transform Group").property("ADBE Scale").expression = "[100 + 4*Math.sin(time*0.6), 100 + 4*Math.sin(time*0.6)]";
        try {
            var blur = glow.property("ADBE Effect Parade").addProperty("ADBE Gaussian Blur 2");
            blur.property("ADBE Gaussian Blur 2-0001").setValue(220);
        } catch (eBlur) {}

        // 8-Point Celestial Rosette Watermark
        var rosette = bgComp.layers.addShape();
        rosette.name = "Mihrab_8Point_Rosette";
        var rGrp = rosette.property("ADBE Root Vectors Group").addProperty("ADBE Vector Group").property("ADBE Vectors Group");
        var star = rGrp.addProperty("ADBE Vector Shape - Star");
        star.property("ADBE Vector Star Type").setValue(1); // Star
        star.property("ADBE Vector Star Points").setValue(8);
        star.property("ADBE Vector Star Outer Radius").setValue(Math.round(Math.min(w, h) * 0.24));
        star.property("ADBE Vector Star Inner Radius").setValue(Math.round(Math.min(w, h) * 0.14));
        var rStroke = rGrp.addProperty("ADBE Vector Graphic - Stroke");
        rStroke.property("ADBE Vector Stroke Color").setValue(PALETTE.SAGE_TEAL);
        rStroke.property("ADBE Vector Stroke Width").setValue(1.5);
        rStroke.property("ADBE Vector Stroke Opacity").setValue(14);
        rosette.property("ADBE Transform Group").property("ADBE Position").setValue([w * 0.5, h * 0.42]);
        rosette.property("ADBE Transform Group").property("ADBE Rotate Z").expression = "time * 3.5";

        // Deterministic Starfield
        var starCount = 18;
        for (var i = 0; i < starCount; i++) {
            var sx = ((i * 397 + 113) % 94 + 3) / 100.0 * w;
            var sy = ((i * 251 + 79) % 58 + 4) / 100.0 * h;
            var sr = (i % 3 === 0) ? 2.2 : 1.3;
            var bop = 22 + (i % 4) * 10;
            addStarDot(bgComp, i + 1, sx, sy, sr, bop);
        }

        return bgComp;
    }

    var sky16x9 = buildLivingSkyPrecomp(1920, 1080, 30, "AWBAH_Sky_16x9");
    var sky9x16 = buildLivingSkyPrecomp(1080, 1920, 30, "AWBAH_Sky_9x16");
    var sky1x1  = buildLivingSkyPrecomp(1080, 1080, 24, "AWBAH_Sky_1x1");

    // -------------------------------------------------------------------------
    // 5. Master Comp 1 — 16:9 Launch Film (1920x1080, 30s)
    // -------------------------------------------------------------------------
    function buildMaster16x9() {
        var comp = proj.items.addComp("AWBAH_Promo_16x9_4K", 1920, 1080, 1.0, 30.0, FPS);
        comp.parentFolder = fMasters;
        comp.bgColor = PALETTE.OLED_BG;

        var skyLyr = comp.layers.add(sky16x9);
        skyLyr.name = "Living_Sky_BG";

        // Optional Audio Track (Basmalat Opening)
        if (assets.basmala) {
            var aud = comp.layers.add(assets.basmala);
            aud.name = "Intro_Basmala_Optional";
            aud.startTime = 0.3;
            try {
                aud.property("ADBE Audio Group").property("ADBE Audio Levels").setValue([-10, -10]);
            } catch (eAud) {}
        }

        // BEAT 1 (0.0 - 5.2s): Brand Reveal
        if (assets.icon) {
            var iconLyr = addFootageLayer(comp, assets.icon, "Brand_Icon", [960, 340], 22, 0.0, 5.2);
            setKeysEase(iconLyr.property("ADBE Transform Group").property("ADBE Scale"), [0.0, 0.9, 4.7, 5.2], [[14, 14], [22, 22], [22, 22], [18, 18]], 78, 30);
            setKeysEase(iconLyr.property("ADBE Transform Group").property("ADBE Opacity"), [0.0, 0.65, 4.7, 5.2], [0, 100, 100, 0], 65, 35);
        }
        addTextLayer(comp, "B1_Title_AWBAH", "AWBAH", FONT_BOLD, 96, 260, PALETTE.PEARL, [960, 535], 0.35, 5.2, true);
        addTextLayer(comp, "B1_Subtitle_AR", "الصلاة والقرآن والأذكار، بهدوء", FONT_BOLD, 44, 0, PALETTE.SOFT_SAGE, [960, 625], 0.65, 5.2, true);
        addGlassPill(comp, "B1_Pill", [960, 725], [560, 56], 0.9, 5.2, true);
        addTextLayer(comp, "B1_Pill_Text", "FIRST LAUNCH  ·  ZERO ADS  ·  ZERO TRACKING", FONT_REG, 22, 110, PALETTE.PEARL, [960, 733], 0.95, 5.2, true);

        // BEAT 2 (4.8 - 11.2s): Liquid Glass Mihrab + Living Sky + 33,809 Towns
        if (assets.today) {
            var pToday = addFootageLayer(comp, assets.today, "Phone_Today_Mihrab", [560, 540], 45, 4.8, 11.2);
            setKeysEase(pToday.property("ADBE Transform Group").property("ADBE Position"), [4.8, 5.8, 10.6, 11.2], [[560, 680], [560, 540], [560, 520], [560, 440]], 78, 30);
            setKeysEase(pToday.property("ADBE Transform Group").property("ADBE Opacity"), [4.8, 5.4, 10.6, 11.2], [0, 100, 100, 0], 60, 40);
        }
        addTextLayer(comp, "B2_Header", "iOS 26 LIQUID GLASS MIHRAB", FONT_BOLD, 48, 90, PALETTE.PEARL, [1320, 390], 5.1, 11.2, true);
        addTextLayer(comp, "B2_Ar", "محراب زجاجي وسماء حيّة بالوقت الحقيقي", FONT_BOLD, 38, 0, PALETTE.SOFT_SAGE, [1320, 465], 5.3, 11.2, true);
        addGlassPill(comp, "B2_Pill_1", [1320, 565], [640, 62], 5.5, 11.2, false);
        addTextLayer(comp, "B2_P1_Txt", "Real-Time Sun, Moon Phases & 24h Eclipse Alerts", FONT_REG, 24, 20, PALETTE.PEARL, [1320, 574], 5.55, 11.2, true);
        addGlassPill(comp, "B2_Pill_2", [1320, 650], [640, 62], 5.7, 11.2, true);
        addTextLayer(comp, "B2_P2_Txt", "33,809 GeoNames Towns Offline · Dark, Light & System", FONT_REG, 24, 20, PALETTE.PEARL, [1320, 659], 5.75, 11.2, true);

        // BEAT 3 (10.8 - 17.2s): 604-Page Mushaf + Pinch Zoom + 55 Reciters + 243+ Callers
        var trioData = [
            { item: assets.quran,  name: "Phone_Quran_SideL", x: 350, sc: 37, rot: -6 },
            { item: assets.adhan,  name: "Phone_Adhan_SideR", x: 850, sc: 37, rot:  6 },
            { item: assets.mushaf, name: "Phone_Mushaf_Hero", x: 600, sc: 43, rot:  0 }
        ];
        for (var t = 0; t < trioData.length; t++) {
            var td = trioData[t];
            var pLyr = addFootageLayer(comp, td.item, td.name, [td.x, 545], td.sc, 10.8 + t * 0.12, 17.2);
            if (pLyr) {
                pLyr.property("ADBE Transform Group").property("ADBE Rotate Z").setValue(td.rot);
                setKeysEase(pLyr.property("ADBE Transform Group").property("ADBE Position"), [10.8 + t * 0.12, 11.7 + t * 0.12], [[td.x, 690], [td.x, 545]], 76, 30);
                setKeysEase(pLyr.property("ADBE Transform Group").property("ADBE Opacity"), [10.8 + t * 0.12, 11.4, 16.6, 17.2], [0, 100, 100, 0], 60, 40);
            }
        }
        addTextLayer(comp, "B3_Title", "604-PAGE MUSHAF", FONT_BOLD, 52, 90, PALETTE.PEARL, [1420, 395], 11.1, 17.2, true);
        addTextLayer(comp, "B3_Ar", "تكبير بإصبعين · تفسير QuranEnc · ٦ خطوط", FONT_BOLD, 34, 0, PALETTE.SOFT_SAGE, [1420, 468], 11.3, 17.2, true);
        addGlassPill(comp, "B3_Pill_1", [1420, 565], [580, 62], 11.5, 17.2, false);
        addTextLayer(comp, "B3_P1_Txt", "55 Verified Reciters · 3x PNG Ayah Share", FONT_REG, 24, 20, PALETTE.PEARL, [1420, 574], 11.55, 17.2, true);
        addGlassPill(comp, "B3_Pill_2", [1420, 650], [580, 62], 11.7, 17.2, true);
        addTextLayer(comp, "B3_P2_Txt", "243+ Adhan Callers · Custom Local Audio", FONT_REG, 24, 20, PALETTE.PEARL, [1420, 659], 11.75, 17.2, true);

        // BEAT 4 (16.8 - 24.2s): 13 Themeable Widgets + Wear OS + Hardware Haptics & Side Dhikr
        if (assets.widgets) {
            var wPanel = addFootageLayer(comp, assets.widgets, "Widgets_Board_Scroll", [520, 820], 34, 16.8, 24.2);
            setKeysEase(wPanel.property("ADBE Transform Group").property("ADBE Position"), [16.8, 23.8], [[520, 820], [520, 260]], 40, 40);
            setKeysEase(wPanel.property("ADBE Transform Group").property("ADBE Opacity"), [16.8, 17.4, 23.6, 24.2], [0, 100, 100, 0], 60, 40);
        }
        if (assets.wHome) {
            var wh = addFootageLayer(comp, assets.wHome, "Watch_Home", [1180, 740], 66, 17.2, 24.2);
            setKeysEase(wh.property("ADBE Transform Group").property("ADBE Opacity"), [17.2, 17.8, 23.6, 24.2], [0, 100, 100, 0], 60, 40);
        }
        if (assets.wTasbih) {
            var wt = addFootageLayer(comp, assets.wTasbih, "Watch_Tasbih", [1460, 740], 66, 17.4, 24.2);
            setKeysEase(wt.property("ADBE Transform Group").property("ADBE Opacity"), [17.4, 18.0, 23.6, 24.2], [0, 100, 100, 0], 60, 40);
        }
        addTextLayer(comp, "B4_Title", "13 THEMEABLE WIDGETS", FONT_BOLD, 48, 80, PALETTE.PEARL, [1340, 300], 17.1, 24.2, true);
        addTextLayer(comp, "B4_Ar", "١٣ ويدجت حيّة + ساعة Wear OS + نسمة ذكر", FONT_BOLD, 34, 0, PALETTE.SOFT_SAGE, [1340, 372], 17.3, 24.2, true);
        addGlassPill(comp, "B4_Pill", [1340, 470], [660, 62], 17.5, 24.2, true);
        addTextLayer(comp, "B4_P_Txt", "Hardware Vibrator Haptics · Floating Side Dhikr · 4 Widget Themes", FONT_REG, 22, 15, PALETTE.PEARL, [1340, 479], 17.55, 24.2, true);

        // BEAT 5 (23.8 - 30.0s): Final Cross-Platform Launch CTA
        if (assets.cover) {
            var cov = addFootageLayer(comp, assets.cover, "Hero_Cover_Backdrop", [960, 540], 122, 23.8, 30.0);
            setKeysEase(cov.property("ADBE Transform Group").property("ADBE Scale"), [23.8, 30.0], [[126, 126], [118, 118]], 40, 40);
            setKeysEase(cov.property("ADBE Transform Group").property("ADBE Opacity"), [23.8, 24.6, 29.5, 30.0], [0, 45, 45, 0], 60, 40);
        }
        if (assets.icon) {
            var fIcon = addFootageLayer(comp, assets.icon, "End_Icon", [960, 300], 20, 24.0, 30.0);
            setKeysEase(fIcon.property("ADBE Transform Group").property("ADBE Opacity"), [24.0, 24.6, 29.6, 30.0], [0, 100, 100, 0], 60, 40);
        }
        addTextLayer(comp, "B5_Wordmark", "AWBAH", FONT_BOLD, 104, 280, PALETTE.PEARL, [960, 495], 24.1, 30.0, true);
        addTextLayer(comp, "B5_Tag", "ANDROID  ·  WEAR OS  ·  iOS  ·  WEB", FONT_REG, 30, 180, PALETTE.SOFT_SAGE, [960, 590], 24.3, 30.0, true);
        addGlassPill(comp, "B5_CTA_Pill", [960, 705], [520, 68], 24.5, 30.0, true);
        addTextLayer(comp, "B5_CTA_Txt", "awbah.pages.dev", FONT_BOLD, 32, 60, PALETTE.PEARL, [960, 716], 24.55, 30.0, true);

        return comp;
    }

    // -------------------------------------------------------------------------
    // 6. Master Comp 2 — 9:16 Vertical Reel / Shorts (1080x1920, 30s)
    // -------------------------------------------------------------------------
    function buildMaster9x16() {
        var comp = proj.items.addComp("AWBAH_Reel_9x16", 1080, 1920, 1.0, 30.0, FPS);
        comp.parentFolder = fMasters;
        comp.bgColor = PALETTE.OLED_BG;

        comp.layers.add(sky9x16).name = "Living_Sky_BG";

        // Top persistent header lockup (Safe zone y=240..420)
        if (assets.icon) {
            var ic = addFootageLayer(comp, assets.icon, "Top_Icon", [540, 250], 14, 0.0, 30.0);
            setKeysEase(ic.property("ADBE Transform Group").property("ADBE Opacity"), [0.0, 0.6, 29.5, 30.0], [0, 100, 100, 0], 60, 40);
        }
        addTextLayer(comp, "R_Wordmark", "AWBAH", FONT_BOLD, 68, 250, PALETTE.PEARL, [540, 385], 0.2, 30.0, true);

        // Beat 1 (0 - 6s): Hook
        addTextLayer(comp, "R_B1_Ar", "الصلاة والقرآن والأذكار، بهدوء", FONT_BOLD, 44, 0, PALETTE.SOFT_SAGE, [540, 500], 0.5, 6.0, true);
        addGlassPill(comp, "R_B1_Pill", [540, 600], [680, 64], 0.7, 6.0, true);
        addTextLayer(comp, "R_B1_En", "ZERO ADS · ZERO TRACKING · PURE OLED", FONT_REG, 24, 90, PALETTE.PEARL, [540, 609], 0.75, 6.0, true);
        if (assets.today) {
            var rToday0 = addFootageLayer(comp, assets.today, "R_Today_Hero", [540, 1180], 46, 0.9, 6.0);
            setKeysEase(rToday0.property("ADBE Transform Group").property("ADBE Opacity"), [0.9, 1.5, 5.5, 6.0], [0, 100, 100, 0], 60, 40);
        }

        // Beat 2 (5.8 - 13s): Living Sky & Liquid Glass
        addTextLayer(comp, "R_B2_En", "REAL-TIME SUN, MOON & ECLIPSES", FONT_BOLD, 38, 60, PALETTE.PEARL, [540, 500], 5.8, 13.0, true);
        addTextLayer(comp, "R_B2_Ar", "محراب زجاجي · ٣٣,٨٠٩ مدينة حول العالم", FONT_REG, 32, 0, PALETTE.SOFT_SAGE, [540, 565], 6.0, 13.0, true);
        if (assets.qibla) {
            var rQibla = addFootageLayer(comp, assets.qibla, "R_Qibla", [540, 1160], 46, 6.0, 13.0);
            setKeysEase(rQibla.property("ADBE Transform Group").property("ADBE Position"), [6.0, 6.9], [[540, 1320], [540, 1160]], 76, 30);
            setKeysEase(rQibla.property("ADBE Transform Group").property("ADBE Opacity"), [6.0, 6.6, 12.5, 13.0], [0, 100, 100, 0], 60, 40);
        }

        // Beat 3 (12.8 - 20s): 604-Page Mushaf & 55 Reciters & 243+ Callers
        addTextLayer(comp, "R_B3_En", "604-PAGE MUSHAF · 55 RECITERS", FONT_BOLD, 40, 60, PALETTE.PEARL, [540, 500], 12.8, 20.0, true);
        addTextLayer(comp, "R_B3_Ar", "تكبير بإصبعين · تفسير QuranEnc · +٢٤٣ أذان", FONT_REG, 30, 0, PALETTE.SOFT_SAGE, [540, 565], 13.0, 20.0, true);
        if (assets.mushaf) {
            var rMushaf = addFootageLayer(comp, assets.mushaf, "R_Mushaf", [410, 1160], 43, 13.0, 20.0);
            setKeysEase(rMushaf.property("ADBE Transform Group").property("ADBE Opacity"), [13.0, 13.6, 19.5, 20.0], [0, 100, 100, 0], 60, 40);
        }
        if (assets.adhan) {
            var rAdhan = addFootageLayer(comp, assets.adhan, "R_Adhan", [700, 1220], 39, 13.2, 20.0);
            setKeysEase(rAdhan.property("ADBE Transform Group").property("ADBE Opacity"), [13.2, 13.8, 19.5, 20.0], [0, 100, 100, 0], 60, 40);
        }

        // Beat 4 (19.8 - 25.5s): 13 Widgets + Wear OS + Haptics
        addTextLayer(comp, "R_B4_En", "13 WIDGETS · WEAR OS · HAPTICS", FONT_BOLD, 40, 60, PALETTE.PEARL, [540, 500], 19.8, 25.5, true);
        addTextLayer(comp, "R_B4_Ar", "اهتزاز مادي فعلي · نسمة ذكر عائمة", FONT_REG, 32, 0, PALETTE.SOFT_SAGE, [540, 565], 20.0, 25.5, true);
        if (assets.widgets) {
            var rWid = addFootageLayer(comp, assets.widgets, "R_Widgets", [540, 1280], 34, 20.0, 25.5);
            setKeysEase(rWid.property("ADBE Transform Group").property("ADBE Position"), [20.0, 25.2], [[540, 1350], [540, 960]], 40, 40);
            setKeysEase(rWid.property("ADBE Transform Group").property("ADBE Opacity"), [20.0, 20.6, 25.0, 25.5], [0, 100, 100, 0], 60, 40);
        }

        // Beat 5 (25.2 - 30s): CTA
        addTextLayer(comp, "R_B5_Platforms", "ANDROID  ·  WEAR OS  ·  iOS  ·  WEB", FONT_REG, 28, 130, PALETTE.SOFT_SAGE, [540, 960], 25.2, 30.0, true);
        addGlassPill(comp, "R_B5_CTA", [540, 1080], [600, 82], 25.4, 30.0, true);
        addTextLayer(comp, "R_B5_URL", "awbah.pages.dev", FONT_BOLD, 40, 70, PALETTE.PEARL, [540, 1094], 25.45, 30.0, true);

        return comp;
    }

    // -------------------------------------------------------------------------
    // 7. Master Comp 3 — 1:1 Square Feed Loop (1080x1080, 24s)
    // -------------------------------------------------------------------------
    function buildMaster1x1() {
        var comp = proj.items.addComp("AWBAH_Square_1x1", 1080, 1080, 1.0, 24.0, FPS);
        comp.parentFolder = fMasters;
        comp.bgColor = PALETTE.OLED_BG;

        comp.layers.add(sky1x1).name = "Living_Sky_BG";

        addTextLayer(comp, "S_Wordmark", "AWBAH", FONT_BOLD, 56, 240, PALETTE.PEARL, [540, 115], 0.0, 24.0, true);
        addTextLayer(comp, "S_Tag", "الصلاة والقرآن والأذكار، بهدوء", FONT_BOLD, 30, 0, PALETTE.SOFT_SAGE, [540, 175], 0.2, 24.0, true);

        var screens = [
            { item: assets.today,  label: "Real-Time Living Sky & Liquid Glass Mihrab", s: 0.4,  e: 6.4 },
            { item: assets.mushaf, label: "604-Page Mushaf · Pinch Zoom · QuranEnc Tafsir", s: 6.0, e: 12.2 },
            { item: assets.adhan,  label: "55 Reciters · 243+ Adhan Callers · 33,809 Towns", s: 11.8, e: 18.0 }
        ];
        for (var i = 0; i < screens.length; i++) {
            var sc = screens[i];
            if (sc.item) {
                var p = addFootageLayer(comp, sc.item, "Sq_Phone_" + (i + 1), [540, 565], 34, sc.s, sc.e);
                setKeysEase(p.property("ADBE Transform Group").property("ADBE Opacity"), [sc.s, sc.s + 0.5, sc.e - 0.5, sc.e], [0, 100, 100, 0], 60, 40);
            }
            addGlassPill(comp, "Sq_Pill_" + (i + 1), [540, 965], [820, 58], sc.s + 0.1, sc.e, i === 0);
            addTextLayer(comp, "Sq_Cap_" + (i + 1), sc.label, FONT_REG, 22, 30, PALETTE.PEARL, [540, 974], sc.s + 0.15, sc.e, true);
        }

        // Beat 4 (17.8 - 24s): End Lockup
        if (assets.wHome) {
            var sw = addFootageLayer(comp, assets.wHome, "Sq_Watch", [540, 530], 78, 17.8, 24.0);
            setKeysEase(sw.property("ADBE Transform Group").property("ADBE Opacity"), [17.8, 18.4, 23.5, 24.0], [0, 100, 100, 0], 60, 40);
        }
        addGlassPill(comp, "Sq_End_Pill", [540, 955], [720, 64], 18.0, 24.0, true);
        addTextLayer(comp, "Sq_End_Txt", "ANDROID · WEAR OS · iOS · WEB  |  awbah.pages.dev", FONT_REG, 22, 40, PALETTE.PEARL, [540, 964], 18.05, 24.0, true);

        return comp;
    }

    var comp16 = buildMaster16x9();
    var comp9  = buildMaster9x16();
    var comp1  = buildMaster1x1();

    // -------------------------------------------------------------------------
    // 8. Queue All 3 Master Comps & Save Project
    // -------------------------------------------------------------------------
    function queueComp(comp, outName) {
        var rqItem = proj.renderQueue.items.add(comp);
        var om = rqItem.outputModule(1);
        om.file = new File(RENDERS_DIR.fsName + "/" + outName);
        return rqItem;
    }

    queueComp(comp16, "AWBAH_Promo_16x9_4K.mov");
    queueComp(comp9,  "AWBAH_Reel_9x16.mov");
    queueComp(comp1,  "AWBAH_Square_1x1.mov");

    var aepFile = new File(MARKETING_DIR.fsName + "/AWBAH_First_Launch.aep");
    proj.save(aepFile);

    app.endUndoGroup();

    try {
        comp16.openInViewer();
    } catch (eView) {}

    var summaryMsg =
        "AWBAH First Launch Promo project created successfully:\n" +
        aepFile.fsName + "\n\n" +
        "Compositions queued in Render Queue:\n" +
        "- AWBAH_Promo_16x9_4K (1920x1080, 30s)\n" +
        "- AWBAH_Reel_9x16 (1080x1920, 30s)\n" +
        "- AWBAH_Square_1x1 (1080x1080, 24s)\n\n" +
        "Next: Click Render in After Effects or send Queue to Adobe Media Encoder 2027 (H.264 MP4).";

    alert(summaryMsg);
    return summaryMsg;
})();
