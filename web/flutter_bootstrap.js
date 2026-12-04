{{flutter_js}}
{{flutter_build_config}}

// Load CanvasKit from this site (not a CDN) so AWBAH works on every network,
// then remove the loading screen once Flutter draws its first frame.
_flutter.loader.load({
  config: { canvasKitBaseUrl: "canvaskit/" },
  onEntrypointLoaded: async function (engineInitializer) {
    const appRunner = await engineInitializer.initializeEngine();
    await appRunner.runApp();
    const l = document.getElementById("loader");
    if (l) l.remove();
  },
});
