<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<% request.setCharacterEncoding("UTF-8"); response.setCharacterEncoding("UTF-8"); %>
<%@include file="header.jsp" %>
<%@ page import="java.util.Date" %>
<%@ page import="java.text.SimpleDateFormat" %>
<%
    Date fechaActual = new Date();
    SimpleDateFormat formateadorFecha = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm");
    String fechaFormateada = formateadorFecha.format(fechaActual);

    HttpSession sesionPedido = request.getSession(false);
    Integer idClienteSesion = null;
    String nombreClienteSesion = "Cliente";
    if (sesionPedido != null) {
        Object idSesionObj = sesionPedido.getAttribute("id_usuario");
        if (idSesionObj instanceof Integer) {
            idClienteSesion = (Integer) idSesionObj;
        } else if (sesionPedido.getAttribute("id") != null) {
            try { idClienteSesion = Integer.parseInt(sesionPedido.getAttribute("id").toString()); } catch (Exception ignore) {}
        }
        if (sesionPedido.getAttribute("user") != null) {
            nombreClienteSesion = sesionPedido.getAttribute("user").toString();
        }
    }
    if (idClienteSesion == null) {
        response.sendRedirect("index.jsp");
        return;
    }
%>

<style>
    .pedido-page { padding: 20px 8px 35px; }
    .pedido-hero {
        background: linear-gradient(135deg, #262a2e 0%, #3a3f44 68%, #d79a2b 100%);
        color: #fff; border-radius: 18px; padding: 24px 28px; margin-bottom: 22px;
        box-shadow: 0 10px 28px rgba(0,0,0,.12); position: relative; overflow: hidden;
    }
    .pedido-hero:after { content:""; position:absolute; width:180px; height:180px; border-radius:50%;
        right:-55px; top:-75px; background:rgba(255,255,255,.08); }
    .pedido-hero h2 { margin:0 0 7px; font-weight:700; letter-spacing:.2px; }
    .pedido-hero p { margin:0; opacity:.9; }
    .pedido-user-chip { display:inline-flex; align-items:center; gap:9px; margin-top:15px; padding:8px 13px;
        border-radius:999px; background:rgba(255,255,255,.14); font-weight:600; }
    .pedido-card { background:#fff; border:1px solid #eceff2; border-radius:16px; box-shadow:0 6px 20px rgba(31,38,45,.07);
        margin-bottom:18px; overflow:hidden; }
    .pedido-card-head { padding:15px 18px; background:#fafafa; border-bottom:1px solid #edf0f2; display:flex; align-items:center; gap:10px; }
    .pedido-card-head i { color:#c88919; font-size:18px; }
    .pedido-card-head strong { color:#30343a; font-size:15px; }
    .pedido-card-body { padding:18px; }
    .pedido-page .form-control { border-radius:9px; min-height:42px; border-color:#dfe3e7; box-shadow:none; }
    .pedido-page .form-control:focus { border-color:#d49a2d; box-shadow:0 0 0 2px rgba(212,154,45,.13); }
    .pedido-page label { color:#454b50; font-weight:600; margin-bottom:6px; }
    .location-card { border:1px dashed #d4d8dc; border-radius:12px; padding:14px; background:#fcfcfc; margin-bottom:13px; transition:.2s; }
    .location-card.is-ready { border-style:solid; border-color:#d6a13e; background:#fffaf0; }
    .location-title { display:flex; align-items:center; justify-content:space-between; margin-bottom:10px; font-weight:700; color:#34393e; }
    .location-badge { font-size:11px; padding:4px 8px; border-radius:999px; background:#eceff1; color:#6b737a; }
    .location-card.is-ready .location-badge { background:#e8f5ea; color:#2d7b3f; }
    .route-line { width:2px; height:20px; background:linear-gradient(#d79a2b,#d8dde1); margin:-5px 0 -5px 25px; }
    .price-box { border-radius:14px; padding:17px; background:#292d31; color:#fff; margin-top:8px; }
    .price-box .price-value { font-size:28px; font-weight:800; line-height:1.1; letter-spacing:.3px; }
    .price-box small { color:rgba(255,255,255,.72)!important; }
    .price-box .btn { border-radius:9px; font-weight:700; }

    /* El desglose usa fondo claro dentro de una caja oscura.
       Se fuerzan colores oscuros para evitar texto blanco ilegible. */
    #desglosePrecio .price-breakdown {
        background:#f4f6f8; color:#20262c; border:1px solid #d6dce1; border-radius:9px;
        padding:11px 12px; line-height:1.35;
    }
    #desglosePrecio .breakdown-title { color:#20262c; font-weight:800; margin-bottom:7px; }
    #desglosePrecio .breakdown-item { padding:7px 0; border-bottom:1px solid #dde2e6; }
    #desglosePrecio .breakdown-item:last-of-type { border-bottom:0; }
    #desglosePrecio .breakdown-row { display:flex; justify-content:space-between; gap:12px; align-items:flex-start; }
    #desglosePrecio .breakdown-name { color:#27313a; font-weight:600; }
    #desglosePrecio .breakdown-price { color:#20262c; font-weight:800; white-space:nowrap; }
    #desglosePrecio .breakdown-calc,
    #desglosePrecio small.breakdown-calc { display:block; color:#66717b!important; font-size:12px; margin-top:2px; }
    #desglosePrecio .breakdown-total {
        display:flex; justify-content:space-between; gap:12px; margin-top:8px; padding-top:9px;
        border-top:2px solid #c8cfd5; color:#182026; font-size:15px; font-weight:800;
    }
    .steps-mini { display:flex; gap:8px; flex-wrap:wrap; margin-top:16px; }
    .steps-mini span { background:rgba(255,255,255,.11); border:1px solid rgba(255,255,255,.13); border-radius:9px; padding:6px 10px; font-size:12px; }
    .detail-modern { border-radius:16px!important; border:1px solid #eceff2!important; box-shadow:0 6px 20px rgba(31,38,45,.07)!important; overflow:hidden; }
    .detail-modern .panel-heading { background:#fafafa!important; border-bottom:1px solid #edf0f2!important; padding:15px 18px!important; }
    .detail-modern .panel-body { padding:20px!important; }
    #resultados tr { transition:.15s; }
    #resultados tr:hover { background:#fff8e9; }
    .pedido-actions .btn { border-radius:9px; min-width:135px; font-weight:600; }
    .pedido-tools-row { margin-top:18px; align-items:stretch; }
    .pedido-inline-card, .price-box-inline { height:100%; }
    .compat-table { margin-bottom:0; font-size:12px; }
    .compat-table thead th { background:#24282c; color:#ffc107; border-color:#343a40; font-size:11px; text-transform:uppercase; vertical-align:middle; }
    .compat-table td { vertical-align:middle; }
    .compat-driver { font-weight:700; color:#2c3338; }
    .compat-vehicle { color:#5f6972; font-size:11px; }
    .compat-rating { white-space:nowrap; font-weight:700; color:#8b6500; }
    .compat-more { border-top:1px solid #eceff2; padding:10px 0 2px; text-align:center; }
    .compat-more .btn { border-radius:999px; font-size:12px; font-weight:700; }
    @media(max-width:991px){ .pedido-hero{padding:20px;} .price-box .price-value{font-size:24px;} .pedido-tools-row>div+div{margin-top:14px;} }
</style>

<div class="content-wrapper">
    <section class="content">
        <form action="#" id="form" enctype="multipart/form-data" method="POST" role="form" class="form-horizontal form-groups-bordered">
            <input type="hidden" id="listar" name="listar" value="cargar"/>
            <input type="hidden" name="idusuario" id="idusuario" value="<%= idClienteSesion %>">

            <div class="pedido-page">
                <div class="pedido-hero">
                    <h2><i class="fas fa-truck-moving"></i> Solicitar un nuevo flete</h2>
                    <p>Armá tu envío en pocos pasos. Elegí el vehículo, marcá la ruta y detallá lo que necesitás transportar.</p>
                    <div class="pedido-user-chip"><i class="fas fa-user-circle"></i> Pedido de <%= nombreClienteSesion %></div>
                    <div class="steps-mini">
                        <span><i class="fas fa-sliders-h"></i> 1. Datos</span>
                        <span><i class="fas fa-route"></i> 2. Ruta</span>
                        <span><i class="fas fa-box-open"></i> 3. Carga</span>
                        <span><i class="fas fa-check"></i> 4. Confirmar</span>
                    </div>
                </div>

                <div class="row">
                <div class="col-lg-4">
                    <div class="pedido-card">
                        <div class="pedido-card-head"><i class="fas fa-clipboard-list"></i><strong>Datos del servicio</strong></div>
                        <div class="pedido-card-body">
                            <div class="form-group">
                                <label for="idtipovehiculo"><i class="fas fa-shuttle-van"></i> Tipo de vehículo</label>
                                <select class="form-control" name="idtipovehiculo" id="idtipovehiculo" required>
                                    <option value="">Seleccione un tipo</option>
                                </select>
                            </div>
                            <div class="form-group">
                                <label for="metodopago_texto"><i class="fas fa-university"></i> Método de pago</label>
                                <input type="text" class="form-control" id="metodopago_texto" value="Transferencia bancaria" readonly>
                                <input type="hidden" name="metodopago" id="metodopago" value="">
                                <small class="form-text text-muted"><i class="fas fa-lock mr-1"></i>FLETEX utiliza únicamente transferencia bancaria para los pedidos.</small>
                            </div>
                            <div class="form-group mb-0">
                                <label><i class="far fa-calendar-alt"></i> Fecha y hora del envío</label>
                                <input class="form-control" type="datetime-local" name="fecha_hora_envio" id="fecha_hora_envio" value="<%= fechaFormateada %>" min="<%= fechaFormateada %>" required>
                            </div>
                        </div>
                    </div>

                    <div class="pedido-card">
                        <div class="pedido-card-head"><i class="fas fa-route"></i><strong>Ruta del flete</strong></div>
                        <div class="pedido-card-body">
                            <div class="location-card" id="cardOrigen">
                                <div class="location-title"><span><i class="fas fa-circle" style="color:#d79a2b"></i> Origen</span><span class="location-badge" id="badgeOrigen">Pendiente</span></div>
                                <div class="input-group">
                                    <input class="form-control" type="text" name="origen_gps" id="origen_gps" placeholder="Elegí el punto de salida" readonly required>
                                    <div class="input-group-append">
                                        <button class="btn btn-outline-secondary btn-mapa-ubicacion" type="button" onclick="abrirMapa('origen_gps')" title="Seleccionar origen"><i class="fas fa-map-marker-alt"></i></button>
                                    </div>
                                </div>
                                <input type="hidden" name="origenciudad" id="origenciudad">
                                <input type="hidden" name="origenbarrio" id="origenbarrio">
                                <div class="row mt-2">
                                    <div class="col-6"><input class="form-control" type="text" id="origenciudad_texto" placeholder="Ciudad" readonly></div>
                                    <div class="col-6"><input class="form-control" type="text" id="origenbarrio_texto" placeholder="Barrio / zona" readonly></div>
                                </div>
                            </div>
                            <div class="route-line"></div>
                            <div class="location-card" id="cardDestino">
                                <div class="location-title"><span><i class="fas fa-map-pin" style="color:#555"></i> Destino</span><span class="location-badge" id="badgeDestino">Pendiente</span></div>
                                <div class="input-group">
                                    <input class="form-control" type="text" name="destino_gps" id="destino_gps" placeholder="Elegí el punto de llegada" readonly required>
                                    <div class="input-group-append">
                                        <button class="btn btn-outline-secondary btn-mapa-ubicacion" type="button" onclick="abrirMapa('destino_gps')" title="Seleccionar destino"><i class="fas fa-map-marker-alt"></i></button>
                                    </div>
                                </div>
                                <input type="hidden" name="destinociudad" id="destinociudad">
                                <input type="hidden" name="destinobarrio" id="destinobarrio">
                                <div class="row mt-2">
                                    <div class="col-6"><input class="form-control" type="text" id="destinociudad_texto" placeholder="Ciudad" readonly></div>
                                    <div class="col-6"><input class="form-control" type="text" id="destinobarrio_texto" placeholder="Barrio / zona" readonly></div>
                                </div>
                            </div>
                            <small class="text-muted"><i class="fas fa-info-circle"></i> La ciudad y el barrio se detectan automáticamente según el GPS.</small>
                        </div>
                    </div>

                    <input type="hidden" name="precio_estimado" id="precio_estimado" value="">
                    <input type="hidden" name="idestado" id="idestado" value="1">
                </div><!-- /col-lg-4 -->

                <div class="col-lg-8">
                    <div class="row">
                        <div class="col-lg-12">
                            <div class="panel panel-border panel-warning widget-s-1 detail-modern">
                                <div class="panel-heading">
                                    <h4 class="mb"><i class="fa fa-box-open"></i> <strong>¿Qué vas a transportar?</strong></h4>
                                </div>
                                <div class="panel-body">
                                    <div id="error"></div>
                                    
                                    <div class="row">
                                        <div class="col-md-5">
                                            <div class="form-group">
                                                <label for="idtipocarga" class="control-label">Tipo de carga: <span class="text-danger">*</span></label>
                                                <select class="form-control" name="idtipocarga" id="idtipocarga">
                                                    <option value="">Seleccione un tipo de carga</option>
                                                </select>
                                            </div>
                                        </div>

                                        <div class="col-md-2">
                                            <div class="form-group">
                                                <label for="cantidad" class="control-label">Cantidad: <span class="text-danger">*</span></label>
                                                <input class="form-control number" value="1" type="number" min="1" name="cantidad" id="cantidad" placeholder="Cantidad">
                                            </div>
                                        </div>

                                        <div class="col-md-3">
                                            <div class="form-group">
                                                <label for="descripcion" class="control-label">Descripción <span class="text-danger">*</span></label>
                                                <input class="form-control" type="text" name="descripcion" id="descripcion" placeholder="Ej: alfombra, heladera, cocina a gas">
                                            </div>
                                        </div>

                                        <div class="col-md-2">
                                            <div class="form-group">
                                                <label>&nbsp;</label>
                                                <button type="button" name="agregar" id="agregarDetalle" class="btn btn-primary btn-block">
                                                    <span class="fa fa-plus"></span> Agregar
                                                </button>
                                            </div>
                                        </div>
                                    </div>

                                    <hr>

                                    <div class="row">
                                        <div class="col-md-12">
                                            <div class="table-responsive">
                                                <table class="table table-striped table-bordered dt-responsive nowrap" id="carrito">
                                                    <thead>
                                                        <tr>
                                                            <th>Tipo de carga</th>
                                                            <th>Cantidad</th>
                                                            <th>Descripción</th>
                                                            <th>Acción</th>
                                                        </tr>
                                                    </thead>
                                                    <tbody id="resultados">
                                                        <!-- Los detalles se cargan aquí -->
                                                    </tbody>
                                                </table>
                                            </div>
                                        </div>
                                    </div>


                                    <div class="row pedido-tools-row">
                                        <div class="col-lg-7 mb-3 mb-lg-0">
                                            <div class="pedido-card pedido-inline-card mb-0" id="cardCompatibles">
                                                <div class="pedido-card-head">
                                                    <i class="fas fa-user-check"></i>
                                                    <strong>Choferes disponibles para este pedido</strong>
                                                </div>
                                                <div class="pedido-card-body py-2" id="vehiculosCompatibles">
                                                    <div class="text-muted small py-2"><i class="fas fa-info-circle mr-1"></i>Agrega los tipos de carga para ver los choferes compatibles.</div>
                                                </div>
                                            </div>
                                        </div>
                                        <div class="col-lg-5">
                                            <div class="price-box price-box-inline mt-0">
                                                <div class="d-flex justify-content-between align-items-start">
                                                    <div>
                                                        <small>PRECIO ESTIMADO</small>
                                                        <div class="price-value"><span id="precioVisual">Gs. 0</span></div>
                                                    </div>
                                                    <i class="fas fa-calculator fa-2x" style="opacity:.35"></i>
                                                </div>
                                                <button class="btn btn-warning btn-block mt-3" type="button" onclick="calcularPrecio()"><i class="fas fa-sync-alt"></i> Calcular precio</button>
                                                <small class="d-block mt-2">Una tarifa por cada tipo de carga diferente. La cantidad es informativa.</small>
                                                <div id="desglosePrecio" class="mt-2"></div>
                                            </div>
                                        </div>
                                    </div>

                                    <div class="modal-footer pedido-actions">
                                        <button class="btn btn-outline-danger" type="reset" onclick="cancelarPedido()">
                                            <span class="fa fa-times"></span> Cancelar
                                        </button>
                                        <button type="button" name="btn-submit" id="btn-submit" class="btn btn-primary" onclick="registrarPedido()">
                                            <span class="fa fa-save"></span> Registrar
                                        </button>
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div><!-- /row -->
                </div><!-- /col-lg-8 END SECTION MIDDLE -->
            </div>
                </div><!-- /.pedido-page -->
                    <div class="modal fade" id="modalMapa" tabindex="-1" role="dialog" aria-hidden="true">
    <div class="modal-dialog modal-lg" role="document">
        <div class="modal-content">
            <div class="modal-header">
                <h5 class="modal-title"><i class="fas fa-map-marker-alt"></i> Seleccione la ubicación</h5>
                <button type="button" class="close" data-dismiss="modal" aria-label="Close">
                    <span aria-hidden="true">&times;</span>
                </button>
            </div>
            <div class="modal-body">
                <p class="text-muted">Haga clic en el mapa para marcar el punto, o busque una dirección.</p>
                <input type="text" class="form-control mb-2" id="buscarDireccion" placeholder="Buscar dirección...">
                <div class="alert alert-light border py-2 mb-2">
                    <strong><i class="fas fa-location-dot"></i> Ubicación detectada:</strong>
                    <span id="ubicacionDetectadaTexto">Seleccione un punto en el mapa.</span>
                </div>
                <div id="mapaSeleccion" style="height: 400px; width: 100%;"></div>
                <p class="mt-2"><strong>Coordenadas seleccionadas:</strong> <span id="coordsSeleccionadas">Ninguna</span></p>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-secondary" data-dismiss="modal">Cancelar</button>
                <button type="button" class="btn btn-primary" id="btnConfirmarUbicacion" onclick="confirmarUbicacion()">
                    <i class="fas fa-check"></i> Confirmar ubicación
                </button>
            </div>
        </div>
    </div>
</div>
        </form>
    </section>
</div>

<script>
    var mapaLeaflet = null;
var marcadorActual = null;
var campoDestinoActual = null; // 'origen_gps' o 'destino_gps'
var coordsTemp = null;
var ubicacionTemp = null; // {ciudad, barrio, direccion}
var consultaUbicacionActual = 0;

// Define el centro inicial del mapa para Paraguay.
var LAT_DEFAULT = -25.2637;
var LNG_DEFAULT = -57.5759;

var idPedidoActual = null;
var pedidoEsNuevo = false;
var detallesSesion = []; // {idDetalle, idTipoCarga, nombreTipoCarga, cantidadAgregada, cantidadTotal, descripcion, operacion}
var compatiblesExpandido = false;


function abrirMapa(idCampo) {
    campoDestinoActual = idCampo;
    coordsTemp = null;
    ubicacionTemp = null;
    $("#coordsSeleccionadas").text("Ninguna");
    $("#ubicacionDetectadaTexto").text("Seleccione un punto en el mapa.");
    $("#buscarDireccion").val('');

    $("#modalMapa").modal('show');

    $("#modalMapa").off('shown.bs.modal').on('shown.bs.modal', function() {
        if (mapaLeaflet === null) {
            mapaLeaflet = L.map('mapaSeleccion').setView([LAT_DEFAULT, LNG_DEFAULT], 13);
            L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
                attribution: '&copy; OpenStreetMap contributors',
                maxZoom: 19
            }).addTo(mapaLeaflet);

            mapaLeaflet.on('click', function(e) {
                colocarMarcador(e.latlng.lat, e.latlng.lng);
            });
        } else {
            mapaLeaflet.invalidateSize();
        }

        // Si el campo ya tenía coordenadas cargadas, mostrarlas al reabrir
        var valorActual = $("#" + idCampo).val();
        if (valorActual) {
            var partes = valorActual.split(",");
            if (partes.length === 2) {
                var lat = parseFloat(partes[0].trim());
                var lng = parseFloat(partes[1].trim());
                if (!isNaN(lat) && !isNaN(lng)) {
                    mapaLeaflet.setView([lat, lng], 15);
                    colocarMarcador(lat, lng);
                    return;
                }
            }
        }
        // Si no había nada cargado, resetear vista
        mapaLeaflet.setView([LAT_DEFAULT, LNG_DEFAULT], 13);
        if (marcadorActual) {
            mapaLeaflet.removeLayer(marcadorActual);
            marcadorActual = null;
        }
    });
}

function colocarMarcador(lat, lng) {
    if (marcadorActual) {
        mapaLeaflet.removeLayer(marcadorActual);
    }
    marcadorActual = L.marker([lat, lng]).addTo(mapaLeaflet);
    coordsTemp = lat.toFixed(6) + ", " + lng.toFixed(6);
    ubicacionTemp = null;
    $("#coordsSeleccionadas").text(coordsTemp);
    $("#ubicacionDetectadaTexto").html('<i class="fas fa-spinner fa-spin"></i> Identificando ciudad y barrio...');
    detectarUbicacionGPS(lat, lng);
}

// Geocodificación inversa: convierte el punto GPS en ciudad/barrio informativos.
function detectarUbicacionGPS(lat, lng) {
    var numeroConsulta = ++consultaUbicacionActual;
    $.ajax({
        url: "https://nominatim.openstreetmap.org/reverse",
        data: {
            lat: lat,
            lon: lng,
            format: "jsonv2",
            addressdetails: 1,
            zoom: 18,
            "accept-language": "es"
        },
        dataType: "json",
        success: function(resp) {
            if (numeroConsulta !== consultaUbicacionActual) return;
            var a = (resp && resp.address) ? resp.address : {};
            var ciudad = a.city || a.town || a.municipality || a.village || a.city_district || a.county || "";
            var barrio = a.suburb || a.neighbourhood || a.quarter || a.residential || a.city_district || "";
            var direccion = resp && resp.display_name ? resp.display_name : "";

            if (!ciudad) {
                ubicacionTemp = null;
                $("#ubicacionDetectadaTexto").html('<span class="text-danger">No se pudo identificar la ciudad. Pruebe con un punto más preciso.</span>');
                return;
            }
            if (!barrio) barrio = "ZONA NO IDENTIFICADA";

            ubicacionTemp = { ciudad: ciudad, barrio: barrio, direccion: direccion };
            $("#ubicacionDetectadaTexto").html(
                '<strong>' + escaparHtml(ciudad) + '</strong> - ' + escaparHtml(barrio)
            );
        },
        error: function() {
            if (numeroConsulta !== consultaUbicacionActual) return;
            ubicacionTemp = null;
            $("#ubicacionDetectadaTexto").html('<span class="text-danger">No fue posible consultar la ubicación. Verifique su conexión a Internet.</span>');
        }
    });
}

function confirmarUbicacion() {
    if (!coordsTemp) {
        mostrarMensaje("Haga clic en el mapa para seleccionar un punto", "danger");
        return;
    }
    if (!ubicacionTemp || !ubicacionTemp.ciudad) {
        mostrarMensaje("Espere a que el sistema identifique la ciudad y el barrio", "danger");
        return;
    }

    // El servidor busca la ciudad/barrio en las tablas actuales. Si todavía no existen,
    // los registra para mantener las claves foráneas sin permitir inconsistencias manuales.
    $.ajax({
        type: "POST",
        url: "controlador/pedidos.jsp",
        data: {
            tipo: "resolverubicacion",
            ciudad: ubicacionTemp.ciudad,
            barrio: ubicacionTemp.barrio
        },
        dataType: "json",
        success: function(resp) {
            if (!resp || resp.estado !== "ok") {
                mostrarMensaje("No se pudo registrar la ubicación: " + (resp && resp.mensaje ? resp.mensaje : "respuesta inválida"), "danger");
                return;
            }

            $("#" + campoDestinoActual).val(coordsTemp);
            if (campoDestinoActual === "origen_gps") {
                $("#origenciudad").val(resp.idCiudad);
                $("#origenbarrio").val(resp.idBarrio);
                $("#origenciudad_texto").val(resp.ciudad);
                $("#origenbarrio_texto").val(resp.barrio);
            } else {
                $("#destinociudad").val(resp.idCiudad);
                $("#destinobarrio").val(resp.idBarrio);
                $("#destinociudad_texto").val(resp.ciudad);
                $("#destinobarrio_texto").val(resp.barrio);
            }

            $("#modalMapa").modal('hide');
            actualizarEstadoRutaVisual();
            mostrarMensaje("Ubicación confirmada: " + resp.ciudad + " - " + resp.barrio, "success");

            if ($("#origen_gps").val() && $("#destino_gps").val() && detallesSesion.length > 0) {
                calcularPrecio();
            }
        },
        error: function(xhr) {
            mostrarMensaje("Error al guardar la ciudad y el barrio detectados", "danger");
            console.error(xhr.responseText);
        }
    });
}

function escaparHtml(texto) {
    return String(texto || "")
        .replace(/&/g, "&amp;")
        .replace(/</g, "&lt;")
        .replace(/>/g, "&gt;")
        .replace(/"/g, "&quot;")
        .replace(/'/g, "&#039;");
}

// Buscador de direcciones usando Nominatim (gratuito, de OpenStreetMap)
$(document).on('keypress', '#buscarDireccion', function(e) {
    if (e.which === 13) { // Enter
        e.preventDefault();
        var direccion = $(this).val();
        if (!direccion.trim()) return;

        $.ajax({
            url: "https://nominatim.openstreetmap.org/search",
            data: { q: direccion, format: "json", limit: 1 },
            success: function(resultados) {
                if (resultados && resultados.length > 0) {
                    var lat = parseFloat(resultados[0].lat);
                    var lng = parseFloat(resultados[0].lon);
                    mapaLeaflet.setView([lat, lng], 16);
                    colocarMarcador(lat, lng);
                } else {
                    mostrarMensaje("No se encontró la dirección", "danger");
                }
            },
            error: function() {
                mostrarMensaje("Error al buscar la dirección", "danger");
            }
        });
    }
});


$(document).ready(function() {
    rellenartipovehiculo();
    rellenarmetodopago();
    rellenartiposcarga();
    actualizarEstadoRutaVisual();
    actualizarPrecioVisual();

    $("#agregarDetalle").click(function() {
        agregarDetalle();
    });
});


function rellenartipovehiculo() {
    $.ajax({ type: "post", url: "controlador/pedidos.jsp", data: {tipo: 'rellenartipovehiculo'},
        success: function(r) { $("#idtipovehiculo").html('<option value="">Seleccione un tipo</option>' + r); } });
}
function rellenarmetodopago() {
    $.ajax({
        type: "post",
        url: "controlador/pedidos.jsp",
        data: {tipo: 'rellenarmetodopago'},
        success: function(r) {
            var opciones = $('<select>' + r + '</select>').find('option');
            if (opciones.length > 0) {
                var opcion = opciones.first();
                $("#metodopago").val(opcion.val());
                $("#metodopago_texto").val(opcion.text());
            } else {
                $("#metodopago").val('');
                $("#metodopago_texto").val('Transferencia bancaria no configurada');
                mostrarMensaje("No está configurado el método Transferencia bancaria.", "danger");
            }
        },
        error: function() {
            $("#metodopago").val('');
            $("#metodopago_texto").val('Transferencia bancaria no disponible');
            mostrarMensaje("No se pudo cargar el método de pago.", "danger");
        }
    });
}
function rellenartiposcarga() {
    $.ajax({ type: "post", url: "controlador/pedidos.jsp", data: {tipo: 'rellenartiposcarga'},
        success: function(r) { $("#idtipocarga").html('<option value="">Seleccione un tipo de carga</option>' + r); } });
}

// Valida los datos de cabecera (solo hace falta la primera vez, cuando aún no existe idPedidoActual)
function validarCabecera() {
    var campos = [
        {id: "idtipovehiculo", msg: "Seleccione un tipo de vehículo"},
        {id: "metodopago", msg: "Seleccione un método de pago"},
        {id: "fecha_hora_envio", msg: "Ingrese fecha y hora de envío"},
        {id: "origen_gps", msg: "Seleccione el punto GPS de origen"},
        {id: "origenciudad", msg: "No se pudo identificar la ciudad de origen"},
        {id: "origenbarrio", msg: "No se pudo identificar el barrio o zona de origen"},
        {id: "destino_gps", msg: "Seleccione el punto GPS de destino"},
        {id: "destinociudad", msg: "No se pudo identificar la ciudad de destino"},
        {id: "destinobarrio", msg: "No se pudo identificar el barrio o zona de destino"}
    ];
    for (var i = 0; i < campos.length; i++) {
        if (!$("#" + campos[i].id).val()) {
            mostrarMensaje(campos[i].msg, "danger");
            return false;
        }
    }
    return true;
}

// Al presionar "Agregar": crea el pedido (si hace falta) y siempre inserta/actualiza el detalle en la BD
function agregarDetalle() {
    var idTipoCarga = $("#idtipocarga").val();
    var cantidad = $("#cantidad").val();
    var descripcion = $("#descripcion").val();

    if (!idTipoCarga) { mostrarMensaje("Seleccione un tipo de carga", "danger"); return; }
    if (!cantidad || parseInt(cantidad) < 1) { mostrarMensaje("Ingrese una cantidad válida (mínimo 1)", "danger"); return; }
    if (!descripcion.trim()) { mostrarMensaje("Ingrese una descripción", "danger"); return; }

    // El precio ya no depende del detalle individual ni de la cantidad.
    // Se calculará una sola vez por cada TIPO DE CARGA distinto del pedido.

    // Si todavía no hay pedido en curso, la cabecera tiene que estar completa
    if (!idPedidoActual && !validarCabecera()) return;

    var data = $("#form").serialize();
    data += "&tipo=agregardetalle";
    data += "&idtipocarga=" + idTipoCarga;
    data += "&cantidad=" + cantidad;
    data += "&descripcion=" + encodeURIComponent(descripcion);
    if (idPedidoActual) data += "&idpedido=" + idPedidoActual;

    $.ajax({
        type: "POST",
        url: "controlador/pedidos.jsp",
        data: data,
        dataType: "json",
        success: function(resp) {
            if (resp.estado !== "ok") {
                mostrarMensaje("Error: " + resp.mensaje, "danger");
                return;
            }

            if (!idPedidoActual) {
                idPedidoActual = resp.idPedido;
                pedidoEsNuevo = resp.esNuevoPedido;
                bloquearCabecera(true);
            }

            // Si ya existía un detalle con este tipo de carga, actualizamos
            var existente = null;
            for (var i = 0; i < detallesSesion.length; i++) {
                if (detallesSesion[i].idDetalle === resp.idDetalle) { 
                    existente = detallesSesion[i]; 
                    break; 
                }
            }
            
            if (existente) {
                existente.cantidadAgregada += resp.cantidadAgregada;
                existente.cantidadTotal = resp.cantidadTotal;
                // Mostrar exactamente el texto que PostgreSQL confirmó que quedó guardado.
                existente.descripcion = resp.descripcionCompleta || (resp.cantidadAgregada + " x " + resp.descripcion);
            } else {
                detallesSesion.push({
                    idDetalle: resp.idDetalle,
                    idTipoCarga: resp.idTipoCarga,
                    nombreTipoCarga: resp.nombreTipoCarga,
                    cantidadAgregada: resp.cantidadAgregada,
                    cantidadTotal: resp.cantidadTotal,
                    descripcion: resp.descripcionCompleta || (resp.cantidadAgregada + " x " + resp.descripcion),
                    operacion: resp.operacion
                });
            }

            actualizarTablaDetalles();
            invalidarPrecio();
            cargarVehiculosCompatibles();
            $("#idtipocarga").val('');
            $("#cantidad").val('1');
            $("#descripcion").val('');
            
            // Recalcular precio automáticamente sumando cada tipo de carga diferente
            if ($("#origen_gps").val() && $("#destino_gps").val()) {
                calcularPrecio();
            }
            
            mostrarMensaje("Detalle guardado en el pedido #" + idPedidoActual, "success");
        },
        error: function(xhr, status, error) {
            mostrarMensaje("Error: " + error, "danger");
        }
    });
}

function actualizarTablaDetalles() {
    var html = '';
    if (detallesSesion.length === 0) {
        html = '<tr><td colspan="4" class="text-center text-muted">No hay detalles agregados</td></tr>';
    } else {
        for (var i = 0; i < detallesSesion.length; i++) {
            var d = detallesSesion[i];
            html += '<tr>';
            html += '<td>' + d.nombreTipoCarga + '</td>';
            html += '<td>' + d.cantidadTotal + '</td>';
            html += '<td style="white-space:pre-line">' + d.descripcion + '</td>';
            html += '<td><button type="button" class="btn btn-danger btn-sm" onclick="eliminarDetalle(' + d.idDetalle + ')"><i class="fa fa-trash"></i></button></td>';
            html += '</tr>';
        }
    }
    $("#resultados").html(html);
}

// Basurero: revierte en la BD lo que se agregó en esta sesión para ese detalle puntual
function eliminarDetalle(idDetalle) {
    var idx = -1;
    for (var i = 0; i < detallesSesion.length; i++) {
        if (detallesSesion[i].idDetalle === idDetalle) { idx = i; break; }
    }
    if (idx === -1) return;
    var d = detallesSesion[idx];

    $.ajax({
        type: "POST",
        url: "controlador/pedidos.jsp",
        data: {
            tipo: "eliminardetalle",
            iddetalle: d.idDetalle,
            operacion: d.operacion,
            cantidadagregada: d.cantidadAgregada
        },
        dataType: "json",
        success: function(resp) {
            if (resp.estado !== "ok") {
                mostrarMensaje("Error: " + resp.mensaje, "danger");
                return;
            }
            detallesSesion.splice(idx, 1);
            actualizarTablaDetalles();
            invalidarPrecio();
            cargarVehiculosCompatibles();
            if (detallesSesion.length > 0 && $("#origen_gps").val() && $("#destino_gps").val()) {
                calcularPrecio();
            } else {
                invalidarPrecio();
            }
            mostrarMensaje("Detalle eliminado", "info");
        },
        error: function(xhr, status, error) {
            mostrarMensaje("Error: " + error, "danger");
        }
    });
}

function cargarVehiculosCompatibles(){
    compatiblesExpandido = false;
    if(!idPedidoActual || detallesSesion.length===0){
        $("#vehiculosCompatibles").html('<div class="text-muted small py-2"><i class="fas fa-info-circle mr-1"></i>Agrega los tipos de carga para ver los choferes compatibles.</div>'); return;
    }
    $("#vehiculosCompatibles").html('<div class="text-muted py-2"><i class="fas fa-spinner fa-spin mr-1"></i>Buscando choferes compatibles...</div>');
    $.getJSON('controlador/pedidos.jsp',{tipo:'vehiculoscompatibles',idpedido:idPedidoActual},function(r){
        if(!r.ok){ $("#vehiculosCompatibles").html('<div class="text-danger small py-2">'+escaparHtml(r.mensaje||'No se pudo consultar la compatibilidad.')+'</div>'); return; }
        if(!r.vehiculos.length){ $("#vehiculosCompatibles").html('<div class="alert alert-info mb-0"><i class="fas fa-search mr-1"></i>No hay vehículos registrados que cubran <strong>todos</strong> los tipos de carga agregados y el tipo de vehículo solicitado.</div>'); return; }
        var h='<div class="table-responsive"><table class="table table-sm table-hover compat-table"><thead><tr><th>Chofer</th><th>Vehículo</th><th class="text-center">Calificación</th></tr></thead><tbody>';
        r.vehiculos.forEach(function(v,i){
            var extra=i>=3?' compat-extra-row d-none':'';
            h+='<tr class="'+extra.trim()+'">'+
               '<td><div class="compat-driver"><i class="fas fa-user mr-1"></i>'+escaparHtml(v.chofer)+'</div><div class="compat-vehicle">'+escaparHtml(v.cargas)+'</div></td>'+
               '<td><strong>'+escaparHtml(v.marca+' '+v.modelo)+'</strong><div class="compat-vehicle">Chapa: '+escaparHtml(v.chapa)+'</div></td>'+
               '<td class="text-center compat-rating"><i class="fas fa-star mr-1"></i>'+Number(v.puntuacion||0).toFixed(1)+'</td></tr>';
        });
        h+='</tbody></table></div>';
        if(r.vehiculos.length>3){
            h+='<div class="compat-more"><button type="button" class="btn btn-outline-warning btn-sm" id="btnVerCompatibles" onclick="toggleCompatibles()"><i class="fas fa-chevron-down mr-1"></i>Ver más ('+(r.vehiculos.length-3)+')</button></div>';
        } else {
            h+='<div class="small text-muted pt-2"><i class="fas fa-check-circle mr-1 text-success"></i>'+r.vehiculos.length+' chofer'+(r.vehiculos.length===1?' compatible':'es compatibles')+' encontrado'+(r.vehiculos.length===1?'':'s')+'.</div>';
        }
        $("#vehiculosCompatibles").html(h);
    });
}

function toggleCompatibles(){
    compatiblesExpandido=!compatiblesExpandido;
    $(".compat-extra-row").toggleClass("d-none",!compatiblesExpandido);
    var btn=$("#btnVerCompatibles");
    if(compatiblesExpandido){
        btn.html('<i class="fas fa-chevron-up mr-1"></i>Ver menos');
    } else {
        var ocultos=$(".compat-extra-row").length;
        btn.html('<i class="fas fa-chevron-down mr-1"></i>Ver más ('+ocultos+')');
    }
}

// Botón Guardar: confirma el pedido -> pasa a estado SOLICITADO y limpia todo
function registrarPedido() {
    if (!idPedidoActual) {
        mostrarMensaje("Agregue al menos un detalle antes de guardar", "danger");
        return;
    }
    if (detallesSesion.length === 0) {
        mostrarMensaje("Agregue al menos un detalle al pedido", "danger");
        return;
    }

    // Obtener el precio calculado.
    var precioEstimado = $("#precio_estimado").val();
    if (!precioEstimado || precioEstimado === "0") {
        mostrarMensaje("Calcule el precio antes de registrar el pedido", "warning");
        return;
    }

    $.ajax({
        type: "POST",
        url: "controlador/pedidos.jsp",
        data: { 
            tipo: "confirmarpedido", 
            idpedido: idPedidoActual,
            precio_estimado: precioEstimado  // Enviar el precio calculado
        },
        dataType: "json",
        success: function(resp) {
            if (resp.estado !== "ok") {
                mostrarMensaje("Error: " + resp.mensaje, "danger");
                return;
            }
            mostrarMensaje("Pedido #" + idPedidoActual + " registrado. Precio: " + formatNumber(precioEstimado) + " Gs", "success");
            setTimeout(function() { limpiarFormulario(); }, 2000);
        },
        error: function(xhr, status, error) {
            mostrarMensaje("Error: " + error, "danger");
        }
    });
}

// Botón Cancelar: revierte todo lo insertado en esta sesión y limpia la pantalla
function cancelarPedido() {
    if (!idPedidoActual) {
        limpiarFormulario();
        return;
    }

    var data = {
        tipo: "cancelarpedido",
        idpedido: idPedidoActual,
        esnuevopedido: pedidoEsNuevo
    };

    // Si el pedido ya existía antes (no es nuevo), mandamos el detalle de lo que hay que revertir puntualmente
    if (!pedidoEsNuevo) {
        var iddetalle = [], operaciondetalle = [], cantidaddetalle = [];
        for (var i = 0; i < detallesSesion.length; i++) {
            iddetalle.push(detallesSesion[i].idDetalle);
            operaciondetalle.push(detallesSesion[i].operacion);
            cantidaddetalle.push(detallesSesion[i].cantidadAgregada);
        }
        data["iddetalle[]"] = iddetalle;
        data["operaciondetalle[]"] = operaciondetalle;
        data["cantidaddetalle[]"] = cantidaddetalle;
    }

    $.ajax({
        type: "POST",
        url: "controlador/pedidos.jsp",
        data: $.param(data, true),
        dataType: "json",
        success: function(resp) {
            mostrarMensaje("Pedido cancelado", "info");
            limpiarFormulario();
        },
        error: function(xhr, status, error) {
            mostrarMensaje("Error al cancelar: " + error, "danger");
            limpiarFormulario();
        }
    });
}

function bloquearCabecera(bloquear) {
    $("#idtipovehiculo, #fecha_hora_envio").prop("disabled", bloquear);
    $(".btn-mapa-ubicacion").prop("disabled", bloquear);
}

function limpiarFormulario() {
    bloquearCabecera(false);
    $("#idusuario").val("<%= idClienteSesion %>");
    $("#idtipovehiculo").val('');
    rellenarmetodopago();
    $("#fecha_hora_envio").val('');
    $("#origenciudad, #origenbarrio, #destinociudad, #destinobarrio").val('');
    $("#origenciudad_texto, #origenbarrio_texto, #destinociudad_texto, #destinobarrio_texto").val('');
    $("#origen_gps, #destino_gps").val('');
    $("#idtipocarga").val('');
    $("#cantidad").val('1');
    $("#descripcion").val('');
    invalidarPrecio();
    compatiblesExpandido = false;
    actualizarEstadoRutaVisual();

    idPedidoActual = null;
    pedidoEsNuevo = false;
    detallesSesion = [];
    actualizarTablaDetalles();
    $("#vehiculosCompatibles").html('<div class="text-muted small"><i class="fas fa-info-circle mr-1"></i>Agrega los tipos de carga para ver quién puede realizar el servicio.</div>');
    $("#error").html('');
}

function mostrarMensaje(mensaje, tipo) {
    var icono = tipo === 'success' ? 'check-circle' : (tipo === 'danger' ? 'exclamation-triangle' : 'info-circle');
    var bgColor = tipo === 'success' ? 'alert-success' : (tipo === 'danger' ? 'alert-danger' : 'alert-info');
    var html = '<div class="alert ' + bgColor + ' alert-dismissible fade show" role="alert">' +
               '<i class="fas fa-' + icono + '"></i> ' + mensaje +
               '<button type="button" class="close" data-dismiss="alert"><span>&times;</span></button></div>';
    $("#error").html(html);
    setTimeout(function() { $("#error").html(''); }, 4000);
}
// Calcular distancia (fórmula de haversine).
function calcularDistancia(lat1, lng1, lat2, lng2) {
    const R = 6371; // Radio de la Tierra en km
    const dLat = (lat2 - lat1) * Math.PI / 180;
    const dLng = (lng2 - lng1) * Math.PI / 180;
    const a = Math.sin(dLat/2) * Math.sin(dLat/2) +
              Math.cos(lat1 * Math.PI / 180) * Math.cos(lat2 * Math.PI / 180) *
              Math.sin(dLng/2) * Math.sin(dLng/2);
    const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1-a));
    return R * c; // Distancia en km
}

function actualizarEstadoRutaVisual() {
    var origenOk = !!$("#origen_gps").val();
    var destinoOk = !!$("#destino_gps").val();
    $("#cardOrigen").toggleClass("is-ready", origenOk);
    $("#cardDestino").toggleClass("is-ready", destinoOk);
    $("#badgeOrigen").text(origenOk ? "Listo" : "Pendiente");
    $("#badgeDestino").text(destinoOk ? "Listo" : "Pendiente");
}

function actualizarPrecioVisual() {
    var n = parseFloat($("#precio_estimado").val() || "0");
    if (isNaN(n)) n = 0;
    $("#precioVisual").text("Gs. " + Math.round(n).toLocaleString("es-PY"));
}

function invalidarPrecio() {
    $("#precio_estimado").val("");
    actualizarPrecioVisual();
    $("#desglosePrecio").empty();
}

// Calcular el precio.
function calcularPrecio() {
    // Verificar que haya detalles
    if (detallesSesion.length === 0) {
        invalidarPrecio();
        mostrarMensaje("Agregue al menos un detalle para calcular el precio", "warning");
        return;
    }
    
    var origenGps = $("#origen_gps").val();
    var destinoGps = $("#destino_gps").val();
    var idTipoVehiculo = $("#idtipovehiculo").val();

    // Validaciones
    if (!origenGps) {
        mostrarMensaje("Debe seleccionar el punto de origen", "danger");
        return;
    }
    if (!destinoGps) {
        mostrarMensaje("Debe seleccionar el punto de destino", "danger");
        return;
    }
    if (!idTipoVehiculo) {
        mostrarMensaje("Seleccione el tipo de vehículo", "danger");
        return;
    }

    // Parsear coordenadas
    var origenCoords = origenGps.split(",");
    var destinoCoords = destinoGps.split(",");
    
    if (origenCoords.length < 2 || destinoCoords.length < 2) {
        mostrarMensaje("Las coordenadas no tienen el formato correcto", "danger");
        return;
    }

    var lat1 = parseFloat(origenCoords[0].trim());
    var lng1 = parseFloat(origenCoords[1].trim());
    var lat2 = parseFloat(destinoCoords[0].trim());
    var lng2 = parseFloat(destinoCoords[1].trim());

    if (isNaN(lat1) || isNaN(lng1) || isNaN(lat2) || isNaN(lng2)) {
        mostrarMensaje("Las coordenadas no son válidas", "danger");
        return;
    }

    // Calcular distancia
    var distanciaKm = calcularDistancia(lat1, lng1, lat2, lng2);
    var distanciaMetros = distanciaKm * 1000;

    // El servidor calcula una tarifa por cada tipo de carga DISTINTO guardado en el pedido.
    // Ej.: Muebles + Muebles + Electrodomésticos = se cobra Muebles una vez + Electrodomésticos una vez.
    if (!idPedidoActual) {
        mostrarMensaje("Agregue al menos un detalle antes de calcular el precio", "warning");
        return;
    }

    mostrarMensaje("Calculando la suma de los tipos de carga del pedido...", "info");

    $.ajax({
        type: "POST",
        url: "controlador/pedidos.jsp",
        data: {
            tipo: 'calcular_tarifa_pedido',
            distancia_metros: distanciaMetros,
            idtipovehiculo: idTipoVehiculo,
            idpedido: idPedidoActual
        },
        dataType: "json",
        success: function(response) {
            if (response.estado === "ok") {
                $("#precio_estimado").val(response.precio_estimado);
                actualizarPrecioVisual();

                var html = '<div class="price-breakdown">' +
                           '<div class="breakdown-title"><i class="fas fa-receipt"></i> Desglose del precio</div>';
                if (response.detalles && response.detalles.length) {
                    for (var i = 0; i < response.detalles.length; i++) {
                        var item = response.detalles[i];
                        html += '<div class="breakdown-item">' +
                                '<div class="breakdown-row">' +
                                    '<span class="breakdown-name">' + item.tipo_carga + '</span>' +
                                    '<span class="breakdown-price">' + formatNumber(item.precio) + ' Gs</span>' +
                                '</div>' +
                                '<small class="breakdown-calc">' + formatNumber(item.tarifa_base) + ' Gs base + ' +
                                    item.distancia_km.toFixed(2) + ' km × ' + formatNumber(item.tarifa_por_km) + ' Gs/km</small>' +
                                '</div>';
                    }
                }
                html += '<div class="breakdown-total"><span>Total estimado</span><span>' +
                        formatNumber(response.precio_estimado) + ' Gs</span></div></div>';
                $("#desglosePrecio").html(html);
                mostrarMensaje("Precio total calculado: " + formatNumber(response.precio_estimado) + " Gs", "success");
            } else {
                mostrarMensaje("Error: " + response.mensaje, "danger");
            }
        },
        error: function(xhr, status, error) {
            console.error("Respuesta del servidor:", xhr.responseText);
            mostrarMensaje("Error al calcular: " + error, "danger");
        }
    });
}

// Dar formato a números con separador de miles.
function formatNumber(num) {
    return num.toString().replace(/\B(?=(\d{3})+(?!\d))/g, ".");
}

// También al cambiar el tipo de vehículo
$("#idtipovehiculo").change(function() {
    invalidarPrecio();
    if ($("#origen_gps").val() && $("#destino_gps").val() && detallesSesion.length > 0) {
        calcularPrecio();
    }
});

// Calcular precio automáticamente al seleccionar GPS
$("#origen_gps, #destino_gps").change(function() {
    if ($("#origen_gps").val() && $("#destino_gps").val() && detallesSesion.length > 0) {
        calcularPrecio();
    }
});
</script>

<%@include file="footer.jsp" %>