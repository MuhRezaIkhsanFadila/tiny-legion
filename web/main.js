/* =====================================================================
   PENGATURAN DOWNLOAD — cukup ubah tiga konstanta di bawah ini.

   DOWNLOAD_URL
     ""                                  -> tombol menampilkan pesan
                                            "Link download sedang disiapkan".
     "https://contoh.com/TinyLegion.exe" -> link penuh (itch.io, GitHub
                                            Releases, Google Drive, dll).
     "/download/TinyLegion.exe"          -> path relatif di situs yang sama
                                            (file diletakkan di folder web).
   Semua tombol download di halaman otomatis memakai link ini.

   VERSION / FILE_SIZE
     Ditampilkan di tombol, tabel spesifikasi, dan footer.
   ===================================================================== */
const DOWNLOAD_URL = "";
const VERSION = "1.0";
const FILE_SIZE = "±120 MB";

(function () {
  "use strict";

  // Isi teks versi & ukuran file di semua tempat.
  document.querySelectorAll(".js-version").forEach(function (el) { el.textContent = VERSION; });
  document.querySelectorAll(".js-size").forEach(function (el) { el.textContent = FILE_SIZE; });

  var url = String(DOWNLOAD_URL || "").trim();
  var buttons = document.querySelectorAll(".js-dl");

  if (url) {
    var sameOrigin = true;
    try { sameOrigin = new URL(url, window.location.href).origin === window.location.origin; }
    catch (e) { sameOrigin = true; }

    buttons.forEach(function (a) {
      a.setAttribute("href", url);
      // Atribut download hanya berlaku untuk file di domain yang sama.
      if (sameOrigin) a.setAttribute("download", "");
      a.setAttribute("data-ready", "true");
    });
    return;
  }

  // Link belum ada: tampilkan pesan di halaman.
  var toast = document.getElementById("toast");
  if (!toast) return;
  var closeBtn = toast.querySelector(".toast-x");
  var timer = null;

  function hide() {
    toast.hidden = true;
    if (timer) { clearTimeout(timer); timer = null; }
  }
  function show() {
    toast.hidden = false;
    if (timer) clearTimeout(timer);
    timer = setTimeout(hide, 6000);
  }

  buttons.forEach(function (a) {
    a.addEventListener("click", function (e) {
      e.preventDefault();
      show();
    });
  });
  if (closeBtn) closeBtn.addEventListener("click", hide);
  document.addEventListener("keydown", function (e) {
    if (e.key === "Escape" && !toast.hidden) hide();
  });
})();
