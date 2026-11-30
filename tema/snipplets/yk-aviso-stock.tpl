{# ---------------------------------------------------------------------------
   "Avisame cuando vuelva" en la ficha del producto.

   EL PROBLEMA: cuando un talle se agota, el tema deshabilita el botón y pone
   "Sin stock". La persona que lo quería se va y no queda rastro de que lo
   quería. Esto le pide el mail y se lo avisa solo cuando vuelve.

   CÓMO SABE QUE ESTÁ AGOTADO: no lo calcula por su cuenta. Mira el botón de
   comprar del tema, que ya lleva la clase "nostock" cuando el talle elegido no
   tiene stock, y lo vigila con un MutationObserver para enterarse cuando la
   persona cambia de talle. Así, si algún día el tema cambia cómo calcula la
   disponibilidad, esto lo sigue sin tocar nada.

   EL TALLE que se guarda es el texto que la persona eligió ("M"), que es lo
   que después se compara contra lo que devuelve Tiendanube.

   DEL OTRO LADO: la función stock-aviso anota el pedido y stock-vigilante
   (un cron, una vez por hora de 10 a 20) revisa el stock y manda el mail.

   PARA PROBARLO: entrar a cualquier producto agotado, por ejemplo
   /productos/remera-hammer/ (al 30/11/2026 no tenía stock en ningún talle).
--------------------------------------------------------------------------- #}
<style>
  .yk-avisame {
    margin: 14px 0 4px;
    padding: 16px;
    border: 1px solid rgba(0,0,0,.14);
    border-radius: 14px;
    background: rgba(0,0,0,.02);
  }
  .yk-avisame[hidden] { display: none; }
  .yk-avisame-titulo {
    font-size: 13px;
    font-weight: 700;
    letter-spacing: .04em;
    text-transform: uppercase;
    margin: 0 0 4px;
  }
  .yk-avisame-bajada {
    font-size: 13px;
    line-height: 1.45;
    opacity: .7;
    margin: 0 0 12px;
  }
  .yk-avisame-fila { display: flex; gap: 8px; flex-wrap: wrap; }
  .yk-avisame-fila input[type="email"] {
    flex: 1 1 180px;
    min-width: 0;
    border: 1px solid rgba(0,0,0,.2);
    border-radius: 999px;
    padding: 10px 16px;
    font-size: 14px;
    background: #fff;
    color: inherit;
  }
  .yk-avisame-fila button {
    border: 0;
    border-radius: 999px;
    padding: 10px 22px;
    font-size: 12px;
    font-weight: 800;
    letter-spacing: .05em;
    text-transform: uppercase;
    background: #000;
    color: #fff;
    cursor: pointer;
  }
  .yk-avisame-fila button[disabled] { opacity: .5; cursor: default; }
  .yk-avisame-estado { font-size: 13px; line-height: 1.45; margin: 10px 0 0; }
  .yk-avisame-estado[hidden] { display: none; }
  .yk-avisame-error { color: #c4331f; }
</style>

<script>
(function () {
  "use strict";

  if (!document.body || !document.body.classList.contains("template-product")) return;

  var FUNCION = "https://givnsohzgsugvrfuftcm.supabase.co/functions/v1/stock-aviso";

  function armar() {
    var boton = document.querySelector(".js-addtocart");
    var form = document.querySelector("#product_form, .js-product-form");
    if (!boton || !form) return false;

    var entrada = form.querySelector('input[name="add_to_cart"]');
    var productId = entrada && parseInt(entrada.value, 10);
    if (!productId) return false;

    if (document.querySelector(".yk-avisame")) return true;

    var caja = document.createElement("div");
    caja.className = "yk-avisame";
    caja.hidden = true;
    caja.innerHTML =
      '<p class="yk-avisame-titulo">Se agotó</p>' +
      '<p class="yk-avisame-bajada">Dejanos tu mail y te avisamos apenas vuelva.</p>' +
      '<div class="yk-avisame-fila">' +
        '<input type="email" placeholder="tu@mail.com" aria-label="Tu mail" autocomplete="email">' +
        '<button type="button">Avisame</button>' +
      '</div>' +
      '<p class="yk-avisame-estado" hidden></p>';

    // Va justo abajo del botón de comprar. Se inserta fuera del <form> del
    // producto a propósito: adentro, el Enter del campo de mail dispararía
    // el "agregar al carrito" del tema.
    var ancla = boton.closest(".js-buy-button-container") || boton;
    (ancla.parentNode || form).insertBefore(caja, ancla.nextSibling);

    var input = caja.querySelector('input[type="email"]');
    var btn = caja.querySelector("button");
    var estado = caja.querySelector(".yk-avisame-estado");

    function decir(texto, esError) {
      estado.textContent = texto;
      estado.hidden = false;
      estado.className = "yk-avisame-estado" + (esError ? " yk-avisame-error" : "");
    }

    // El talle elegido, tal como lo ve la persona. El tema arma un <select>
    // por cada variación (talle, color); si hay más de una, se juntan.
    function talleElegido() {
      var selects = form.querySelectorAll("select.js-variation-option");
      var partes = [];
      for (var i = 0; i < selects.length; i++) {
        var s = selects[i];
        var t = s.options[s.selectedIndex] ? s.options[s.selectedIndex].text.trim() : "";
        if (t) partes.push(t);
      }
      return partes.join(" / ");
    }

    function enviar() {
      var email = (input.value || "").trim();
      if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email)) {
        decir("Revisá el mail, parece que falta algo.", true);
        input.focus();
        return;
      }

      btn.disabled = true;
      var talle = talleElegido();

      fetch(FUNCION, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ productId: productId, talle: talle, email: email })
      })
        .then(function (r) { return r.json(); })
        .then(function (d) {
          if (!d || !d.ok) throw new Error("no ok");
          caja.querySelector(".yk-avisame-fila").hidden = true;
          decir(d.ya
            ? "Ya te teníamos anotado" + (talle ? " para el talle " + talle : "") + ". Te avisamos apenas vuelva."
            : "Listo. Te avisamos apenas vuelva" + (talle ? " el talle " + talle : "") + ".", false);
        })
        .catch(function () {
          btn.disabled = false;
          decir("No pudimos anotarte. Probá de nuevo en un rato.", true);
        });
    }

    btn.addEventListener("click", enviar);
    input.addEventListener("keydown", function (e) {
      if (e.key === "Enter") { e.preventDefault(); enviar(); }
    });

    // Mostrar u ocultar según el talle que esté elegido en este momento.
    function revisar() {
      var agotado = boton.classList.contains("nostock") || boton.disabled;
      if (!agotado) {
        caja.hidden = true;
        return;
      }
      // Si cambió de talle después de anotarse, se vuelve a habilitar el
      // formulario: puede querer anotarse también para el otro talle.
      var fila = caja.querySelector(".yk-avisame-fila");
      var talle = talleElegido();
      if (caja.getAttribute("data-talle") !== talle) {
        caja.setAttribute("data-talle", talle);
        fila.hidden = false;
        btn.disabled = false;
        estado.hidden = true;
      }
      caja.hidden = false;
    }

    // El tema cambia la clase y el disabled del botón cuando se elige otro
    // talle, así que alcanza con vigilar esos dos atributos.
    new MutationObserver(revisar).observe(boton, {
      attributes: true,
      attributeFilter: ["class", "disabled", "value"]
    });
    form.addEventListener("change", revisar);

    revisar();
    return true;
  }

  function intentar(vecesQueQuedan) {
    if (armar()) return;
    if (vecesQueQuedan <= 0) return;
    setTimeout(function () { intentar(vecesQueQuedan - 1); }, 250);
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", function () { intentar(16); });
  } else {
    intentar(16);
  }
})();
</script>
