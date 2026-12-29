// Runs before the page is drawn. 1: a first visit to the root goes to the device's own language; a choice made by hand always wins.
(function () {
  var d = document.documentElement, langs = document.currentScript.dataset.langs;
  try {
    if (langs) {
      var all = langs.split(' '), l = localStorage.getItem('awbah.lang'), w = navigator.languages || [navigator.language], old = { 'in': 'id' };
      for (var i = 0; i < w.length && !l; i++) { var c = w[i].toLowerCase().split('-')[0]; c = old[c] || c; if (all.indexOf(c) >= 0) l = c; }
      l = l || 'en';
      if (l !== 'ar' && all.indexOf(l) >= 0 && !/bot|crawl|spider|lighthouse/i.test(navigator.userAgent)) { location.replace(l + '/' + location.search + location.hash); return; }
    }
  } catch (e) { /* stay in Arabic */ }
  addEventListener('click', function (e) { var a = e.target.closest && e.target.closest('[data-lang]'); if (a) try { localStorage.setItem('awbah.lang', a.lang); } catch (x) { /* private mode */ } });
  // 2: the film needs WebGL 2. Without it, or if it fails to start, the same page is read as an ordinary one.
  try { if (!window.WebGL2RenderingContext || /[?&]plain/.test(location.search)) return; } catch (e) { return; }
  if (parseFloat(getComputedStyle(d).fontSize) > 20) return; // text made much larger in the browser's settings: the ordinary page has room for it, a fixed frame has not
  d.classList.add('film');
  var src = d.dataset.root + 'web.min.js', pre = document.createElement('link'); pre.rel = 'modulepreload'; pre.fetchPriority = 'low'; pre.href = src; document.head.append(pre);
  var begun = false, signs = ['pointerdown', 'touchstart', 'wheel', 'scroll', 'keydown', 'focusin'];
  function begin() { if (begun) return; begun = true; signs.forEach(function (n) { removeEventListener(n, begin, true); }); var m = document.createElement('script'); m.type = 'module'; m.src = src; document.body.append(m); }
  // a first touch on the sound button: only a touch may open the speaker, so it is opened here and the film takes it over
  addEventListener('click', function (e) { var A = window.AudioContext || window.webkitAudioContext; if (!(window.sound && window.sound.play) && A && e.target.closest && e.target.closest('#sound')) { window.awbahAudio = window.awbahAudio || new A(); window.awbahAudio.resume(); } });
  // 3: on a touch screen the first picture stays still until it is touched, so the phone has nothing heavy to do while the page opens.
  addEventListener('DOMContentLoaded', function () {
    if (!matchMedia('(hover: none) and (pointer: coarse)').matches || matchMedia('(max-height:520px) and (min-aspect-ratio:9/10),(max-height:600px) and (max-aspect-ratio:9/10)').matches || scrollY > 0 || location.hash) return begin();
    signs.forEach(function (n) { addEventListener(n, begin, { capture: true, passive: true }); });
  });
  addEventListener('error', function (e) { if (!d.classList.contains('ready') && (e.target === window || e.target.tagName === 'SCRIPT')) d.classList.remove('film'); }, true);
})();
