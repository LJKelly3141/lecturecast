// lecturecast storyboard: each Manim scene plays its sections in order and
// loops while the panel is on screen; a still jumps to its section.
(function () {
  document.querySelectorAll(".sb-manim").forEach(function (box) {
    var vids = Array.prototype.slice.call(box.querySelectorAll(".sb-manim-stage video"));
    var stills = Array.prototype.slice.call(box.querySelectorAll(".sb-still"));
    if (!vids.length) return;
    var cur = 0, visible = false;
    function show(i) {
      vids.forEach(function (v, j) { v.classList.toggle("on", j === i); if (j !== i) v.pause(); });
      stills.forEach(function (s, j) { s.classList.toggle("on", j === i); });
      cur = i;
      var v = vids[i];
      try { v.currentTime = 0; } catch (e) {}
      if (visible) { var p = v.play(); if (p && p.catch) p.catch(function () {}); }
    }
    vids.forEach(function (v, j) {
      v.addEventListener("ended", function () {
        setTimeout(function () { if (cur === j) show((j + 1) % vids.length); }, j === vids.length - 1 ? 1500 : 500);
      });
    });
    stills.forEach(function (s, j) { s.addEventListener("click", function () { visible = true; show(j); }); });
    show(0);
    if ("IntersectionObserver" in window) {
      new IntersectionObserver(function (entries) {
        entries.forEach(function (e) {
          visible = e.isIntersecting;
          if (visible) { var p = vids[cur].play(); if (p && p.catch) p.catch(function () {}); } else vids[cur].pause();
        });
      }, { threshold: 0.4 }).observe(box);
    }
  });
})();
