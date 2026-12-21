// Totaux en direct (EF-05). Calcul en entiers pour reproduire exactement l'arrondi de la base
// (ROUND sur DECIMAL = arrondi a l'entier le plus proche, 0,5 vers le haut).
(function () {
  var panneau = document.getElementById("totaux");
  if (!panneau || panneau.dataset.editable !== "1") return;
  var tauxCent = parseInt(panneau.dataset.taux, 10); // 19,25 % -> 1925

  function centiemes(v) { // "12,5" ou "12.50" -> 1250
    var x = parseFloat(String(v).replace(",", "."));
    return isNaN(x) ? 0 : Math.round(x * 100);
  }
  function entier(v) { var x = parseInt(v, 10); return isNaN(x) ? 0 : x; }
  function demi(n, d) { return Math.floor((2 * n + d) / (2 * d)); } // n/d arrondi, n >= 0
  function espaces(n) { return String(n).replace(/\B(?=(\d{3})+(?!\d))/g, "\u202f"); }
  function val(tr, cls) { var e = tr.querySelector("input." + cls); return e ? e.value : "0"; }

  function recalculer() {
    var ht = 0;
    document.querySelectorAll("tr[data-type]").forEach(function (tr) {
      var ligne;
      if (tr.dataset.type === "fourn") {
        ligne = demi(centiemes(val(tr, "q")) * entier(val(tr, "p")), 100);
      } else {
        ligne = demi(entier(val(tr, "n")) * centiemes(val(tr, "j")) * entier(val(tr, "p")), 100);
      }
      var cellule = tr.querySelector(".total-ligne");
      if (cellule) cellule.textContent = espaces(ligne);
      ht += ligne;
    });
    var pct = document.getElementById("remise_pct");
    var mnt = document.getElementById("remise_montant");
    var exo = document.getElementById("exonere");
    var remise = Math.min(ht, demi(ht * centiemes(pct ? pct.value : 0), 10000) + entier(mnt ? mnt.value : 0));
    var net = ht - remise;
    var tva = (exo && exo.checked) ? 0 : demi(net * tauxCent, 10000);
    document.getElementById("t-ht").textContent = espaces(ht);
    document.getElementById("t-remise").textContent = espaces(remise);
    document.getElementById("t-net").textContent = espaces(net);
    document.getElementById("t-tva").textContent = espaces(tva);
    document.getElementById("t-ttc").textContent = espaces(net + tva);
  }

  document.addEventListener("input", function (e) {
    if (e.target.matches("input")) recalculer();
  });
  document.addEventListener("change", function (e) {
    if (e.target.id === "exonere") recalculer();
  });
  window.recalculerTotaux = recalculer;
})();
