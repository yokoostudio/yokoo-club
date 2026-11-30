{# ==========================================================================
   Yokoo — "Buy the Outfit" (home section)
   Oculta por defecto: solo se ve agregando ?preview_outfit=1 a la URL,
   hasta que se apruebe el lanzamiento. Ver templates/home.tpl.

   Versión 5: retoques de diseño pedidos por Juan sobre la v4 (carrusel +
   panel deslizante) -- bordes redondeados, botón "Comprar" con el mismo
   estilo/ícono que usan las fichas de producto normales del tema
   (clases .btn-link.btn-small-quickshop.cart + svg #bag-small, copiadas
   del HTML real del home), precio en oferta en negrita, badge de
   descuento tipo "OFF" (clases .label.label-accent, también copiadas
   del HTML real), panel translúcido con blur en vez de blanco opaco, y
   scrollbar del panel oculta.
   ========================================================================== #}

{# Yokoo -- los 3 primeros outfits son del drop "The Third Place" y llevan
   gated: true. Eso les pone la clase .yk-outfit__card--soon, que los
   mantiene ocultos hasta el jueves 24/9 a las 20:00 (el mismo interruptor
   horario que destapa la categoría: la clase yk-third-place-live que agrega
   el script de layouts/layout.tpl). Antes de esa hora el carrusel muestra
   sólo los 3 de invierno; después, los del drop abren y los de invierno
   quedan atrás. Pasado el lanzamiento se puede borrar el gated y la regla
   CSS correspondiente. Ojo: los talles están escritos a mano, si
   cambian en el panel hay que actualizarlos acá.

   LOS PRECIOS YA NO (26/11/2026). Los de abajo quedaron como RESPALDO:
   al cargar la página, el script del final le pregunta los precios de hoy
   a la función outfit-precios (que los lee del panel de Tiendanube) y los
   reemplaza, oferta y porcentaje incluidos. Si esa llamada falla o tarda,
   se ven estos y la página no se rompe. Igual conviene que no estén
   disparatados, porque son lo que ve alguien con la conexión cortada. #}
{% set yk_outfits = [
    {
        image: 'images/buy-the-outfit-04.jpg',
        gated: true,
        items: [
            {
                id: 369174314,
                name: 'WORKER PANTS (DARK BLUE)',
                url: '/productos/worker-pants-darkblue/',
                image: '//acdn-us.mitiendanube.com/stores/001/369/674/products/formato-web-lanz-sept-09-705360f0407d306f5a17901184017134-1024-1024.webp',
                price: '$115.900,00',
                compare_at: '',
                discount: 0,
                sizes: ['S', 'M', 'L', 'XL']
            },
            {
                id: 369172843,
                name: 'REMERA OFFLINE (MOCCA-CREAM)',
                url: '/productos/remera-offline-mocca-cream/',
                image: '//acdn-us.mitiendanube.com/stores/001/369/674/products/formato-web-lanz-sept-17-367c4016cd9d60ebc917901180227326-1024-1024.webp',
                price: '$52.800,00',
                compare_at: '',
                discount: 0,
                sizes: ['S', 'M', 'L', 'XL']
            }
        ]
    },
    {
        image: 'images/buy-the-outfit-05.jpg',
        gated: true,
        items: [
            {
                id: 369170409,
                name: 'ZIP COMMUNITY (CREAM)',
                url: '/productos/zip-community-cream/',
                image: '//acdn-us.mitiendanube.com/stores/001/369/674/products/formato-web-lanz-sept-05-c5dedcbf0c7a5ad3fb17901174113839-1024-1024.webp',
                price: '$92.400,00',
                compare_at: '',
                discount: 0,
                sizes: ['S', 'M', 'L']
            },
            {
                id: 369168615,
                name: 'ZIP COMMUNITY (BROWN)',
                url: '/productos/zip-community-brown/',
                image: '//acdn-us.mitiendanube.com/stores/001/369/674/products/descarga-c711e88113c47639db17901173167517-1024-1024.webp',
                price: '$92.400,00',
                compare_at: '',
                discount: 0,
                sizes: ['S', 'M', 'L']
            }
        ]
    },
    {
        image: 'images/buy-the-outfit-06.jpg',
        gated: true,
        items: [
            {
                id: 369165358,
                name: 'REMERA MANGA LARGA CREATIVE DEPT (WHITE)',
                url: '/productos/remera-ml-creativedept/',
                image: '//acdn-us.mitiendanube.com/stores/001/369/674/products/formato-web-lanz-sept-19-68a9fa1b3bdda60ce217901163868408-1024-1024.webp',
                price: '$59.500,00',
                compare_at: '',
                discount: 0,
                sizes: ['S', 'M', 'L', 'XL']
            },
            {
                id: 369176176,
                name: 'STAFF CAP (RED)',
                url: '/productos/staff-cap-red/',
                image: '//acdn-us.mitiendanube.com/stores/001/369/674/products/formato-web-lanz-sept-72-4c0c08717b9cf8fcfe17901189385567-1024-1024.webp',
                price: '$47.500,00',
                compare_at: '',
                discount: 0,
                sizes: []
            }
        ]
    },
    {
        image: 'images/buy-the-outfit-01.jpg',
        items: [
            {
                id: 344419900,
                name: 'BUFANDA STRIPED (ROJO)',
                url: '/productos/bufanda-striped-rojo/',
                image: '//acdn-us.mitiendanube.com/stores/001/369/674/products/formato-web-53-9e0a9139ddf26997cc17788819247197-1024-1024.webp',
                price: '$35.940,00',
                compare_at: '$59.900,00',
                discount: 40,
                sizes: []
            },
            {
                id: 344419433,
                name: 'BEANIE STAR (ROJO/ROSA)',
                url: '/productos/beanie-star-rojo-rosa/',
                image: '//acdn-us.mitiendanube.com/stores/001/369/674/products/formato-web-44-6177c267c96fe49b8b17788817731073-1024-1024.webp',
                price: '$27.930,00',
                compare_at: '$39.900,00',
                discount: 30,
                sizes: []
            },
            {
                id: 344415234,
                name: 'ZIP BLURSTAR (BLACK)',
                url: '/productos/zip-blurstar/',
                image: '//acdn-us.mitiendanube.com/stores/001/369/674/products/formato-web-50-6d78ef15c339a3573917788808327846-1024-1024.webp',
                price: '$99.500,00',
                compare_at: '',
                discount: 0,
                sizes: ['S', 'M', 'L']
            }
        ]
    },
    {
        image: 'images/buy-the-outfit-02.jpg',
        items: [
            {
                id: 332986506,
                name: 'HOODIE CAMPEON - BORDEAUX',
                url: '/productos/hoodie-campeon-bordeaux/',
                image: '//acdn-us.mitiendanube.com/stores/001/369/674/products/have-champ-web-46-539c44264e56dbe45a17740365785233-1024-1024.webp',
                price: '$66.960,00',
                compare_at: '$83.700,00',
                discount: 20,
                sizes: ['S', 'M', 'L']
            }
        ]
    },
    {
        image: 'images/buy-the-outfit-03.jpg',
        items: [
            {
                id: 206749844,
                name: 'REMERA CHERRY',
                url: '/productos/remera-cherry/',
                image: '//acdn-us.mitiendanube.com/stores/001/369/674/products/remeras-blureadas-14-f4536ce8a82e1d9f2e17718554654468-1024-1024.webp',
                price: '$57.900,00',
                compare_at: '',
                discount: 0,
                sizes: ['S', 'M', 'L', 'XL']
            }
        ]
    }
] %}

<section class="yk-outfit" data-store="yk-buy-the-outfit">
    <style>
        .yk-outfit { padding: 56px 0; border-top: 1px solid rgba(0,0,0,0.08); }
        .yk-outfit__track {
            display: flex;
            gap: 16px;
            overflow-x: auto;
            scroll-snap-type: x mandatory;
            padding-bottom: 10px;
            -webkit-overflow-scrolling: touch;
        }
        .yk-outfit__card {
            position: relative;
            flex: 0 0 calc((100% - 32px) / 3);
            aspect-ratio: 2 / 3;
            overflow: hidden;
            scroll-snap-align: start;
            background: #f2f2f2;
            border-radius: 14px;
        }
        /* Outfits del drop "The Third Place": ocultos hasta el jueves 24/9
           a las 20:00. La clase yk-third-place-live la agrega el script de
           layouts/layout.tpl cuando pasa esa hora -- es el mismo interruptor
           que destapa la categoría, así los dos lanzamientos salen juntos y
           no hay que tocar nada en el momento. */
        html:not(.yk-third-place-live) .yk-outfit__card--soon { display: none !important; }
        .yk-outfit__card-photo { position: absolute; inset: 0; cursor: pointer; }
        .yk-outfit__card-photo img { width: 100%; height: 100%; object-fit: cover; display: block; }
        .yk-outfit__panel {
            position: absolute;
            left: 0; right: 0; bottom: 0;
            scrollbar-width: none;
            -ms-overflow-style: none;
            background: rgba(255,255,255,0.62);
            backdrop-filter: blur(10px) saturate(1.1);
            -webkit-backdrop-filter: blur(10px) saturate(1.1);
            padding: 14px 16px 6px;
            transform: translateY(100%);
            transition: transform .35s ease;
        }
        {# Hasta 3 productos: el panel crece justo lo necesario para mostrarlos, sin scroll.
           Con 4 o más: se limita a la altura de ~3 items y el resto se scrollea. #}
        .yk-outfit__panel--scroll { max-height: 78%; overflow-y: auto; }
        .yk-outfit__panel::-webkit-scrollbar { display: none; }
        @media (hover: hover) {
            .yk-outfit__card:hover .yk-outfit__panel { transform: translateY(0); }
        }
        .yk-outfit__card.is-open .yk-outfit__panel { transform: translateY(0); }
        .yk-outfit__item { display: flex; gap: 10px; padding: 10px 0; border-bottom: 1px solid rgba(0,0,0,0.12); }
        .yk-outfit__item:last-child { border-bottom: none; }
        .yk-outfit__thumb { flex: 0 0 44px; width: 44px; height: 58px; object-fit: cover; background: #f2f2f2; border-radius: 4px; }
        .yk-outfit__info { flex: 1 1 auto; min-width: 0; }
        .yk-outfit__name { font-weight: 700; text-transform: uppercase; font-size: 11px; margin-bottom: 4px; line-height: 1.25; }
        .yk-outfit__name a { color: inherit; text-decoration: none; }
        .yk-outfit__price-row { font-size: 11px; margin-bottom: 6px; display: flex; align-items: center; gap: 6px; flex-wrap: wrap; }
        .yk-outfit__compare-at { opacity: 0.55; text-decoration: line-through; }
        .yk-outfit__final-price { font-weight: 700; }
        .yk-outfit__sizes { display: flex; flex-wrap: wrap; gap: 10px; margin-bottom: 8px; }
        .yk-outfit__size-option { cursor: pointer; }
        .yk-outfit__size-option input {
            position: absolute;
            opacity: 0;
            width: 1px;
            height: 1px;
            pointer-events: none;
        }
        .yk-outfit__size-option span {
            font-size: 11px;
            font-weight: 300;
            opacity: 0.5;
        }
        .yk-outfit__size-option input:checked + span {
            font-weight: 700;
            opacity: 1;
        }
        .yk-outfit__submit-row { display: inline-flex; align-items: center; gap: 6px; }
        .yk-outfit__submit-row input[type="submit"] { flex: 0 0 auto; padding-right: 0 !important; position: static !important; font-weight: 700 !important; }
        .yk-outfit__cart-icon {
            display: inline-block;
            flex: 0 0 auto;
            width: 12px;
            height: 12px;
            position: static !important;
            pointer-events: none;
        }
        .yk-outfit__buyall { margin-top: 10px; padding-top: 6px; }
        .yk-outfit__buyall-btn {
            display: block;
            width: 100%;
            background: #000;
            color: #fff;
            border: none;
            border-radius: 8px;
            padding: 10px 0;
            font-size: 11px;
            letter-spacing: 0.08em;
            text-transform: uppercase;
            font-weight: 700;
            cursor: pointer;
        }
        .yk-outfit__buyall-btn:disabled { opacity: 0.5; cursor: default; }
        @media (max-width: 767px) {
            .yk-outfit__card { flex-basis: 80%; }
        }
    </style>

    <div class="container">
        <h2 class="section-title h3 mt-3 mb-4 pb-2 text-center">{{ "BUY THE OUTFIT" | translate }}</h2>
        <div class="yk-outfit__track">
            {% for outfit in yk_outfits %}
                <div class="yk-outfit__card{% if outfit.gated %} yk-outfit__card--soon{% endif %}">
                    <div class="yk-outfit__card-photo js-yk-outfit-toggle">
                        <img src="{{ outfit.image | static_url }}" alt="Buy the outfit" loading="lazy">
                    </div>
                    <div class="yk-outfit__panel{% if outfit.items|length > 3 %} yk-outfit__panel--scroll{% endif %}">
                        {% for item in outfit.items %}
                            <div class="yk-outfit__item">
                                <img class="yk-outfit__thumb" src="https:{{ item.image }}" alt="{{ item.name }}" loading="lazy">
                                <div class="yk-outfit__info">
                                    <div class="yk-outfit__name"><a href="{{ item.url }}">{{ item.name }}</a></div>
                                    <div class="yk-outfit__price-row" data-yk-precio="{{ item.id }}">
                                        {% if item.discount %}
                                            <div class="label label-accent" style="padding: 2px 6px; font-size: 10px; border-radius: 6px; font-weight: 700;">
                                                <span class="label-offer-percentage"><span class="js-offer-percentage">{{ item.discount }}</span>%</span>
                                                <span class="label-offer-percentage-text"> OFF</span>
                                            </div>
                                        {% endif %}
                                        {% if item.compare_at %}
                                            <span class="yk-outfit__compare-at">{{ item.compare_at }}</span>
                                        {% endif %}
                                        <span class="yk-outfit__final-price">{{ item.price }}</span>
                                    </div>
                                    <form method="post" action="{{ store.cart_url }}" data-store="yk-outfit-form-{{ item.id }}">
                                        <input type="hidden" name="add_to_cart" value="{{ item.id }}">
                                        {% if item.sizes|length > 0 %}
                                            <div class="yk-outfit__sizes">
                                                {% for size in item.sizes %}
                                                    <label class="yk-outfit__size-option">
                                                        <input type="radio" name="variation[0]" value="{{ size }}"{% if loop.first %} checked{% endif %}>
                                                        <span>{{ size }}</span>
                                                    </label>
                                                {% endfor %}
                                            </div>
                                        {% endif %}
                                        <div class="yk-outfit__submit-row">
                                            <input type="submit" class="btn-link btn-small-quickshop cart" value="{{ 'Comprar' | translate }}">
                                            <svg class="yk-outfit__cart-icon"><use xlink:href="#bag-small"/></svg>
                                        </div>
                                    </form>
                                </div>
                            </div>
                        {% endfor %}
                        {% if outfit.items|length > 1 %}
                            <div class="yk-outfit__buyall">
                                <button type="button" class="yk-outfit__buyall-btn js-yk-buy-outfit">{{ "Comprar outfit" | translate }}</button>
                            </div>
                        {% endif %}
                    </div>
                </div>
            {% endfor %}
        </div>
    </div>

    <script>
    (function () {
        document.querySelectorAll('.js-yk-outfit-toggle').forEach(function (photo) {
            photo.addEventListener('click', function () {
                var card = photo.closest('.yk-outfit__card');
                var wasOpen = card.classList.contains('is-open');
                document.querySelectorAll('.yk-outfit__card.is-open').forEach(function (c) {
                    c.classList.remove('is-open');
                });
                if (!wasOpen) card.classList.add('is-open');
            });
        });
        document.addEventListener('click', function (e) {
            document.querySelectorAll('.yk-outfit__card.is-open').forEach(function (card) {
                if (!card.contains(e.target)) card.classList.remove('is-open');
            });
        });
        document.querySelectorAll('.js-yk-buy-outfit').forEach(function (btn) {
            btn.addEventListener('click', function () {
                var panel = btn.closest('.yk-outfit__panel');
                var forms = panel.querySelectorAll('form[data-store^="yk-outfit-form-"]');
                if (!forms.length) return;
                var cartUrl = forms[0].getAttribute('action');
                var originalText = btn.textContent;
                btn.disabled = true;
                btn.textContent = '...';
                var chain = Promise.resolve();
                forms.forEach(function (form) {
                    chain = chain.then(function () {
                        return fetch(form.getAttribute('action'), {
                            method: 'POST',
                            body: new FormData(form),
                            credentials: 'include'
                        });
                    });
                });
                chain.then(function () {
                    window.location.href = cartUrl;
                }).catch(function () {
                    btn.disabled = false;
                    btn.textContent = originalText;
                    window.location.href = cartUrl;
                });
            });
        });
    })();
    </script>

    {# --- precios de hoy -----------------------------------------------
       Los precios de arriba están escritos a mano y envejecen mal: cada
       vez que se toca un precio en el panel, el carrusel seguía mostrando
       el viejo. Esto le pregunta los de hoy a outfit-precios y los pisa.

       Es a propósito que NO bloquee nada: la página ya se dibujó con los
       precios de respaldo, y esto los corrige cuando llega la respuesta.
       Si la función falla, tarda o el navegador no llega, no se toca
       nada y queda lo que había. ------------------------------------- #}
    <script>
    (function () {
        'use strict';

        var FUNCION = 'https://givnsohzgsugvrfuftcm.supabase.co/functions/v1/outfit-precios';

        var filas = [].slice.call(document.querySelectorAll('.yk-outfit__price-row[data-yk-precio]'));
        if (!filas.length) return;

        var ids = [];
        filas.forEach(function (fila) {
            var id = fila.getAttribute('data-yk-precio');
            if (id && ids.indexOf(id) === -1) ids.push(id);
        });
        if (!ids.length) return;

        var plata = new Intl.NumberFormat('es-AR', {
            minimumFractionDigits: 2,
            maximumFractionDigits: 2
        });
        function pesos(n) { return '$' + plata.format(n); }

        function pintar(fila, datos) {
            var final = fila.querySelector('.yk-outfit__final-price');
            if (!final) return;
            final.textContent = pesos(datos.precio);

            // Precio tachado: se crea si ahora hay oferta y no había, y se
            // saca si la oferta se terminó.
            var tachado = fila.querySelector('.yk-outfit__compare-at');
            if (datos.antes) {
                if (!tachado) {
                    tachado = document.createElement('span');
                    tachado.className = 'yk-outfit__compare-at';
                    fila.insertBefore(tachado, final);
                }
                tachado.textContent = pesos(datos.antes);
            } else if (tachado) {
                tachado.parentNode.removeChild(tachado);
            }

            // Cartelito de porcentaje, con el mismo marcado que usa el tema
            // en las cards de producto.
            var cartel = fila.querySelector('.label-accent');
            if (datos.descuento > 0) {
                if (!cartel) {
                    cartel = document.createElement('div');
                    cartel.className = 'label label-accent';
                    cartel.setAttribute('style', 'padding: 2px 6px; font-size: 10px; border-radius: 6px; font-weight: 700;');
                    cartel.innerHTML = '<span class="label-offer-percentage"><span class="js-offer-percentage"></span>%</span><span class="label-offer-percentage-text"> OFF</span>';
                    fila.insertBefore(cartel, fila.firstChild);
                }
                cartel.querySelector('.js-offer-percentage').textContent = datos.descuento;
            } else if (cartel) {
                cartel.parentNode.removeChild(cartel);
            }
        }

        fetch(FUNCION + '?ids=' + encodeURIComponent(ids.join(',')))
            .then(function (r) { return r.json(); })
            .then(function (d) {
                if (!d || !d.ok || !d.productos) return;
                filas.forEach(function (fila) {
                    var datos = d.productos[fila.getAttribute('data-yk-precio')];
                    if (datos) pintar(fila, datos);
                });
            })
            .catch(function () { /* se quedan los precios de respaldo */ });
    })();
    </script>
</section>
