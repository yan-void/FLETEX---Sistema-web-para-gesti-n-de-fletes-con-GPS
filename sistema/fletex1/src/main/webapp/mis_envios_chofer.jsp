<%@page pageEncoding="UTF-8"%>
<%@page import="java.sql.Statement"%>
<%@page import="java.sql.ResultSet"%>
<%@ include file="header.jsp"%>
<%@include file="WEB-INF/jspf/carga_helpers.jspf"%>
<%@ include file="controlador/conexion.jsp"%>

<%
    // Verificar si es chofer
    HttpSession sesionActual = request.getSession(false);
    boolean esChofer = false;
    int idChofer = 0;
    String nombreChofer = "";
    
    if (sesionActual != null && sesionActual.getAttribute("id") != null) {
        int idUsuario = Integer.parseInt(sesionActual.getAttribute("id").toString());
        Statement st = conn.createStatement();
        ResultSet rs = st.executeQuery("SELECT id_chofer FROM choferes WHERE id_chofer = " + idUsuario);
        if (rs.next()) {
            idChofer = rs.getInt("id_chofer");
            esChofer = true;
            rs = st.executeQuery("SELECT nombre, apellido FROM usuarios WHERE id_usuario = " + idUsuario);
            if (rs.next()) {
                nombreChofer = rs.getString("nombre") + " " + rs.getString("apellido");
            }
        }
        rs.close();
        st.close();
        if (conn != null && !conn.isClosed()) conn.close();
    }
    
    if (!esChofer) {
        if (conn != null && !conn.isClosed()) conn.close();
        response.sendRedirect("dashboard.jsp");
        return;
    }
%>

<link rel="stylesheet" href="css/profile-shipments.css">
<div class="content-wrapper"><div class="content pt-4"><div class="container-fluid">
  <div class="fx-page-head"><div class="row align-items-center"><div class="col-lg-8"><h1><i class="fas fa-truck-moving mr-2"></i>Mis envíos como chofer</h1><p>Gestiona tu servicio activo, controla el GPS y consulta el historial de transportes realizados.</p></div><div class="col-lg-4 text-lg-right head-action"><a href="pedidos_chofer.jsp" class="btn btn-warning font-weight-bold"><i class="fas fa-search-location mr-1"></i> Ver solicitudes</a></div></div></div>

<%String avisoChecklist=(String)sesion.getAttribute("checklist_mensaje"),tipoAvisoChecklist=(String)sesion.getAttribute("checklist_tipo");sesion.removeAttribute("checklist_mensaje");sesion.removeAttribute("checklist_tipo");if(avisoChecklist!=null){%><div class="alert alert-<%="success".equals(tipoAvisoChecklist)?"success":"danger"%>"><%=hc(avisoChecklist)%></div><%}%>
  <%if(gestionesChoferPendientes>0){%><div class="alert alert-warning"><strong>Tienes revisiones o devoluciones pendientes a FLETEX.</strong> <a class="font-weight-bold" href="gestiones_chofer.jsp">Ver solicitudes e importes a devolver (<%=gestionesChoferPendientes%>)</a></div><%}%>
  <div class="mb-3"><a id="enlaceChecklistActivo" class="btn btn-outline-dark mr-1" href="#" style="display:none"><i class="fas fa-tasks mr-1"></i>Revisar carga y entrega</a><a class="btn btn-outline-warning" href="gestiones_chofer.jsp">Revisiones y devoluciones a FLETEX</a></div>
  <div class="card fx-status-card mb-3" id="cardEstadoEnvio"><div class="card-body"><div class="row align-items-center"><div class="col-lg-7"><div class="small text-uppercase font-weight-bold text-muted mb-1">Servicio actual</div><h4 class="font-weight-bold mb-1"><i class="fas fa-route mr-2" style="color:#D49A2A"></i><span id="tituloEstadoEnvio">Esperando pedido</span></h4><p class="text-muted mb-0" id="descripcionEstadoEnvio">Acepta una solicitud para comenzar.</p></div><div class="col-lg-5 text-lg-right mt-3 mt-lg-0"><span class="badge badge-warning mr-2" id="estadoEnvioBadge">Pendiente</span><button class="btn btn-success" id="btnAccionEnvio" style="display:none"><i class="fas fa-play"></i> Iniciar envío</button></div></div><div class="row mt-3"><div class="col-md-4"><span class="text-muted small">Distancia restante</span><div class="font-weight-bold" id="distanciaRestante">-</div></div><div class="col-md-4"><span class="text-muted small">Tiempo estimado</span><div class="font-weight-bold" id="tiempoRestante">-</div></div><div class="col-md-4"><span class="text-muted small">GPS</span><div id="estadoGPS" class="font-weight-bold text-muted">GPS inactivo</div></div></div></div></div>

  <div class="card fx-queue-card mb-3"><div class="card-body"><div class="row align-items-center"><div class="col-lg-3 mb-3 mb-lg-0"><div class="small text-uppercase font-weight-bold text-muted">Viajes reservados</div><div class="fx-queue-count"><span id="queueUsados">0</span><small>/ 3</small></div><div class="text-muted small" id="queueTexto">Puedes aceptar hasta 3 pedidos.</div><div class="progress mt-2" style="height:7px"><div id="queueBarra" class="progress-bar bg-warning" style="width:0%"></div></div></div><div class="col-lg-9"><div class="small text-uppercase font-weight-bold text-muted mb-2">Orden de trabajo</div><div id="queueViajes" class="fx-queue-list"><span class="text-muted">Cargando agenda...</span></div></div></div></div></div>

  <div class="row mb-3"><div class="col-lg-6 mb-2"><div class="card fx-status-card h-100"><div class="card-body d-flex justify-content-between align-items-center"><div><strong><i class="fas fa-satellite mr-2" style="color:#D49A2A"></i>Ubicación real</strong><div class="small text-muted">Comparte tu posición durante un envío activo.</div><div id="detalleGPS" class="small mt-1 text-muted"></div></div><div><button class="btn btn-sm btn-success" id="btnIniciarGPS" onclick="iniciarSeguimientoGPS()"><i class="fas fa-play"></i> Iniciar GPS</button><button class="btn btn-sm btn-danger" id="btnDetenerGPS" onclick="detenerSeguimientoGPS()" style="display:none"><i class="fas fa-stop"></i> Detener</button></div></div></div></div><div class="col-lg-6 mb-2"><div class="card fx-status-card h-100"><div class="card-body"><div class="d-flex justify-content-between align-items-center"><div><strong><i class="fas fa-vial mr-2" style="color:#D49A2A"></i>Simulación GPS</strong><div class="small text-muted">Para pruebas: mueve el camión haciendo clic en el mapa.</div></div><button type="button" class="btn btn-sm btn-warning" id="btnModoSimulacion" onclick="activarModoSimulacion()"><i class="fas fa-vial"></i> Activar</button></div><div id="estadoSimulacion" class="alert alert-warning py-2 mt-2 mb-0" style="display:none"><i class="fas fa-hand-pointer"></i> Simulación activa.<span id="posicionSimuladaTexto"></span></div></div></div></div></div>

  <div class="fx-toolbar mt-2"><div class="fx-tabs"><button class="fx-tab active" type="button" onclick="cambiarTabEnvios('activos',this)">Activos <span class="count" id="countEnviosActivos">0</span></button><button class="fx-tab" type="button" onclick="cambiarTabEnvios('historial',this)">Historial <span class="count" id="countEnviosHistorial">0</span></button><button class="fx-tab" type="button" onclick="cambiarTabEnvios('todos',this)">Todos <span class="count" id="countEnviosTodos">0</span></button></div><div class="row"><div class="col-lg-4 col-md-6 mb-2"><label class="fx-filter-label">Buscar</label><div class="fx-input-wrap"><i class="fas fa-search"></i><input id="filtroEnvioBusqueda" class="form-control" placeholder="Envío, cliente, origen o destino" oninput="aplicarFiltrosEnvios()"></div></div><div class="col-lg-2 col-md-6 mb-2"><label class="fx-filter-label">Estado</label><select id="filtroEnvioEstado" class="form-control" onchange="aplicarFiltrosEnvios()"><option value="todos">Todos</option><option value="ACEPTADO">Aceptado</option><option value="CONFIRMADO">En origen</option><option value="EN_CURSO">En curso</option><option value="EN_DESTINO">En destino</option><option value="PAGADO">Pagado</option><option value="CANCELADO">Cancelado</option></select></div><div class="col-lg-2 col-md-4 mb-2"><label class="fx-filter-label">Desde</label><input type="date" id="filtroEnvioDesde" class="form-control" onchange="aplicarFiltrosEnvios()"></div><div class="col-lg-2 col-md-4 mb-2"><label class="fx-filter-label">Hasta</label><input type="date" id="filtroEnvioHasta" class="form-control" onchange="aplicarFiltrosEnvios()"></div><div class="col-lg-2 col-md-4 mb-2"><label class="fx-filter-label">Filtros</label><button class="btn btn-outline-secondary btn-block fx-clear" type="button" onclick="limpiarFiltrosEnvios()"><i class="fas fa-undo mr-1"></i> Limpiar</button></div></div></div>
  <div class="fx-list-summary"><span>Mostrando <strong id="totalEnviosFiltrados">0</strong> envíos</span><span><i class="fas fa-history mr-1"></i>Los pagados y cancelados quedan disponibles en Historial</span></div><div id="listaEnvios"><div class="fx-empty"><i class="fas fa-spinner fa-pulse"></i><div>Cargando envíos...</div></div></div>

  <div class="card fx-map-card mt-4"><div class="card-header"><h3 class="card-title font-weight-bold"><i class="fas fa-map-marked-alt mr-2" style="color:#D49A2A"></i>Mapa del servicio activo</h3></div><div class="card-body"><div id="mapaChofer" style="height:450px;width:100%;"></div></div></div>
</div></div></div>

<!-- Modal cancelar. -->
<div class="modal fade" id="modalCancelarEnvio" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content">
            <div class="modal-header bg-danger text-white">
                <h5 class="modal-title"><i class="fas fa-exclamation-triangle"></i> Cancelar Envío #<span id="cancelarIdPedido"></span></h5>
                <button type="button" class="close text-white" data-dismiss="modal"><span>&times;</span></button>
            </div>
            <div class="modal-body">
                <div class="alert alert-warning"><i class="fas fa-info-circle"></i> ¿Está seguro que desea cancelar este envío?</div>
                <div class="form-group">
                    <label>Motivo <span class="text-danger">*</span></label>
                    <textarea class="form-control" id="motivoCancelacion" rows="3" placeholder="Ej: Cliente canceló el pedido..."></textarea>
                </div>
                <div id="mensajeCancelar"></div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-secondary" data-dismiss="modal"><i class="fas fa-times"></i> Volver</button>
                <button type="button" class="btn btn-danger" onclick="confirmarCancelar()"><i class="fas fa-trash"></i> Confirmar</button>
            </div>
        </div>
    </div>
</div>

<!-- Modal calificación (chofer). -->
<div class="modal fade" id="modalCalificacionChofer" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content">
            <div class="modal-header bg-warning">
                <h5 class="modal-title"><i class="fas fa-star" style="color: #D49A2A;"></i> Calificar al cliente</h5>
                <button type="button" class="close" data-dismiss="modal"><span>&times;</span></button>
            </div>
            <div class="modal-body text-center">
                <p>¿Cómo calificas al cliente?</p>
                <div class="rating-stars">
                    <i class="fas fa-star" data-value="1" onclick="seleccionarEstrellaChofer(1)"></i>
                    <i class="fas fa-star" data-value="2" onclick="seleccionarEstrellaChofer(2)"></i>
                    <i class="fas fa-star" data-value="3" onclick="seleccionarEstrellaChofer(3)"></i>
                    <i class="fas fa-star" data-value="4" onclick="seleccionarEstrellaChofer(4)"></i>
                    <i class="fas fa-star" data-value="5" onclick="seleccionarEstrellaChofer(5)"></i>
                </div>
                <p id="textoCalificacionChofer" class="text-muted mt-2">Selecciona una puntuación</p>
                <div class="form-group mt-3">
                    <label>Comentario (opcional)</label>
                    <textarea class="form-control" id="comentarioCalificacionChofer" rows="3" placeholder="¿Cómo fue tu experiencia con el cliente?"></textarea>
                </div>
                <div id="mensajeCalificacionChofer"></div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-secondary" data-dismiss="modal">Cancelar</button>
                <button type="button" class="btn btn-primary" onclick="enviarCalificacionChofer()"><i class="fas fa-save"></i> Enviar</button>
            </div>
        </div>
    </div>
</div>

<style>
    .envio-card {
        background: #fff;
        border-radius: 8px;
        padding: 16px 20px;
        box-shadow: 0 2px 8px rgba(0,0,0,0.06);
        border-left: 4px solid #D49A2A;
        margin-bottom: 12px;
        border: 1px solid rgba(0,0,0,0.05);
        transition: all 0.3s ease;
        cursor: pointer;
    }
    .envio-card:hover { box-shadow: 0 4px 16px rgba(0,0,0,0.1); transform: translateX(4px); }
    .envio-card .envio-header {
        display: flex;
        justify-content: space-between;
        align-items: center;
        flex-wrap: wrap;
        gap: 8px;
    }
    .envio-card .envio-id { font-weight: 700; font-size: 1rem; color: #1A1A1A; }
    .envio-card .envio-id span { color: #D49A2A; }
    .envio-card .envio-estado {
        padding: 4px 12px;
        border-radius: 20px;
        font-size: 0.7rem;
        font-weight: 600;
        text-transform: uppercase;
    }
    .envio-estado.aceptado { background: #ffc107; color: #333; }
    .envio-estado.confirmado { background: #17a2b8; color: #fff; }
    .envio-estado.en_curso { background: #17a2b8; color: #fff; }
    .envio-estado.en_destino { background: #28a745; color: #fff; }
    .envio-estado.pagado { background: #28a745; color: #fff; }
    .envio-estado.cancelado { background: #dc3545; color: #fff; }
    .envio-card .envio-info {
        display: grid;
        grid-template-columns: repeat(auto-fit, minmax(150px, 1fr));
        gap: 8px;
        margin-top: 8px;
        font-size: 0.85rem;
        color: #888;
    }
    .envio-card .envio-info i { color: #D49A2A; width: 18px; margin-right: 4px; }
    .envio-card .envio-actions {
        margin-top: 12px;
        border-top: 1px solid rgba(0,0,0,0.05);
        padding-top: 12px;
        display: flex;
        gap: 8px;
        flex-wrap: wrap;
    }
    .btn-accion {
        padding: 6px 16px;
        border-radius: 6px;
        border: none;
        font-weight: 600;
        font-size: 0.8rem;
        transition: all 0.3s ease;
        cursor: pointer;
    }
    .btn-cancelar { background: #dc3545; color: #fff; }
    .btn-cancelar:hover { background: #bd2130; color: #fff; }
    
    .rating-stars i {
        font-size: 2.5rem;
        cursor: pointer;
        color: #ddd;
        transition: all 0.2s ease;
        margin: 0 3px;
    }
    .rating-stars i.active { color: #ffc107; text-shadow: 0 0 10px rgba(255,193,7,0.3); }
    .rating-stars i:hover { transform: scale(1.2); }
    
    @media (max-width: 768px) {
        .envio-card .envio-info { grid-template-columns: 1fr; }
        .envio-card .envio-actions { flex-direction: column; }
        .envio-card .envio-actions .btn-accion { width: 100%; text-align: center; }
    }

.fx-queue-card{border:0;border-left:4px solid #D49A2A;border-radius:10px;box-shadow:0 6px 18px rgba(0,0,0,.06)}
.fx-queue-count{font-size:2rem;font-weight:800;line-height:1;color:#222}.fx-queue-count small{font-size:1rem;color:#888}
.fx-queue-list{display:flex;gap:9px;flex-wrap:wrap}.fx-queue-item{min-width:190px;border:1px solid #e7e7e7;border-radius:9px;padding:9px 12px;background:#fafafa;font-size:.82rem}
.fx-queue-item.current{border-color:#D49A2A;background:#fff8e6}.fx-queue-item strong{display:block}.fx-queue-item small{color:#777}
.envio-card.fx-espera{opacity:.78;border-left:4px solid #adb5bd}.fx-wait-label{font-size:.76rem;font-weight:700;color:#6c757d}
</style>

<script>
var enviosData = [];
var mapaChofer = null;
var idChofer = <%= idChofer %>;
var nombreChofer = "<%= nombreChofer %>";
var watchId = null;
var idPedidoActivo = null;
var ubicacionChofer = null;
var origenCoords = null;
var destinoCoords = null;
var rutaPolyline = null;
var numeroSolicitudRuta = 0;
var marcadorChoferMapa = null;
var marcadorDestinoMapa = null;
var iconoChofer = L.divIcon({
    className: "icono-chofer-fletex",
    html: '<div style="background:#D49A2A;border:3px solid #fff;border-radius:50%;width:38px;height:38px;display:flex;align-items:center;justify-content:center;box-shadow:0 2px 8px rgba(0,0,0,.35);"><i class="fas fa-truck" style="color:#fff;font-size:18px;"></i></div>',
    iconSize: [38, 38],
    iconAnchor: [19, 19],
    popupAnchor: [0, -19]
});
var calificacionSeleccionadaChofer = 0;
var idPedidoCalificacionChofer = 0;
var procesandoLlegadaDestino = false;
var modoSimulacion = false;
var ubicacionSimulada = null;
var estadoPedidoActivo = null;
var intervaloEnvios = null;
var estadoPermisoGPS = 'desconocido';
var gpsAutoIntentado = false;
var ultimoInicioGPSAutomatico = false;

$(document).ready(function() {
    modoSimulacion = localStorage.getItem('fletex_modo_simulacion') === '1';
    iniciarMapaChofer();
    verificarDisponibilidadGPS();
    if (modoSimulacion) prepararInterfazSimulacion();
    cargarEnvios();
    intervaloEnvios = setInterval(cargarEnvios, 3000);
});

// Normalizar estados.
function normalizarEstado(estado) {
    return String(estado || '').trim().toUpperCase().replace(/\s+/g, '_');
}

var tabEnviosActual = 'activos';
function esEnvioHistorial(estado){ estado=normalizarEstado(estado); return estado==='PAGADO'||estado==='CANCELADO'; }
function cambiarTabEnvios(tab,btn){tabEnviosActual=tab;$('.fx-tab').removeClass('active');$(btn).addClass('active');aplicarFiltrosEnvios();}
function aplicarFiltrosEnvios(){
    var q=String($('#filtroEnvioBusqueda').val()||'').trim().toLowerCase(), estado=$('#filtroEnvioEstado').val()||'todos', desde=$('#filtroEnvioDesde').val()||'', hasta=$('#filtroEnvioHasta').val()||'';
    var activos=enviosData.filter(function(e){return !esEnvioHistorial(e.estado);}).length, hist=enviosData.filter(function(e){return esEnvioHistorial(e.estado);}).length;
    $('#countEnviosActivos').text(activos);$('#countEnviosHistorial').text(hist);$('#countEnviosTodos').text(enviosData.length);
    var filtrados=enviosData.filter(function(e){if(tabEnviosActual==='activos'&&esEnvioHistorial(e.estado))return false;if(tabEnviosActual==='historial'&&!esEnvioHistorial(e.estado))return false;if(estado!=='todos'&&normalizarEstado(e.estado)!==estado)return false;if(desde&&e.fecha_iso&&e.fecha_iso<desde)return false;if(hasta&&e.fecha_iso&&e.fecha_iso>hasta)return false;if(q){var t=[e.id,e.cliente,e.origen,e.destino,e.estado].join(' ').toLowerCase();if(t.indexOf(q)===-1)return false;}return true;});
    mostrarEnvios(filtrados);$('#totalEnviosFiltrados').text(filtrados.length);
}
function limpiarFiltrosEnvios(){$('#filtroEnvioBusqueda').val('');$('#filtroEnvioEstado').val('todos');$('#filtroEnvioDesde').val('');$('#filtroEnvioHasta').val('');aplicarFiltrosEnvios();}
function escapeEnvio(v){return String(v==null?'':v).replace(/[&<>\"']/g,function(c){return {'&':'&amp;','<':'&lt;','>':'&gt;','\"':'&quot;',"'":'&#039;'}[c];});}
function progresoEnvio(estado){var e=normalizarEstado(estado),pasos=['ACEPTADO','CONFIRMADO','EN_CURSO','EN_DESTINO','PAGADO'],labels=['Aceptado','Origen','En curso','Destino','Pagado'];if(e==='CANCELADO')return '<div class="mt-3 text-danger small font-weight-bold"><i class="fas fa-ban mr-1"></i>Servicio cancelado</div>';var idx=pasos.indexOf(e),h='<div class="fx-progress-track">';for(var i=0;i<pasos.length;i++)h+='<div class="fx-progress-step '+(i<idx?'done':(i===idx?'current':''))+'">'+labels[i]+'</div>';return h+'</div>';}

function esEstadoOperativo(estado,entregaFinalizada){
    estado=normalizarEstado(estado);
    return estado==='ACEPTADO'||estado==='CONFIRMADO'||estado==='EN_CURSO'||(estado==='EN_DESTINO'&&entregaFinalizada!==true);
}

function fechaEnvioMillis(e){
    if(!e || !e.fecha_envio) return Number.MAX_SAFE_INTEGER;
    var d=new Date(String(e.fecha_envio).replace(' ','T'));
    return isNaN(d.getTime()) ? Number.MAX_SAFE_INTEGER : d.getTime();
}

function obtenerColaActiva(){
    var activos=enviosData.filter(function(e){return esEstadoOperativo(e.estado,e.entrega_finalizada===true);});
    // Si ya hay un viaje en ejecución (CONFIRMADO/EN_CURSO/EN_DESTINO), debe seguir siendo el actual.
    activos.sort(function(a,b){
        var ea=normalizarEstado(a.estado), eb=normalizarEstado(b.estado);
        var pa=(ea==='CONFIRMADO'||ea==='EN_CURSO'||ea==='EN_DESTINO')?0:1;
        var pb=(eb==='CONFIRMADO'||eb==='EN_CURSO'||eb==='EN_DESTINO')?0:1;
        if(pa!==pb) return pa-pb;
        var df=fechaEnvioMillis(a)-fechaEnvioMillis(b);
        return df!==0?df:(a.id-b.id);
    });
    return activos;
}

function renderColaChofer(){
    var cola=obtenerColaActiva(), usados=cola.length;
    $('#queueUsados').text(usados);
    $('#queueBarra').css('width',Math.min(100,(usados/3)*100)+'%');
    $('#queueTexto').text(usados>=3?'Agenda completa. Finaliza o cancela un viaje para aceptar otro.':'Tienes '+(3-usados)+' cupo'+((3-usados)===1?'':'s')+' disponible'+((3-usados)===1?'':'s')+'.');
    var h='';
    if(!cola.length) h='<span class="text-muted"><i class="far fa-calendar-check mr-1"></i>No tienes viajes reservados.</span>';
    cola.forEach(function(e,i){
        h+='<div class="fx-queue-item '+(i===0?'current':'')+'"><strong>'+(i===0?'<i class="fas fa-play-circle mr-1"></i>Viaje actual':'<i class="far fa-clock mr-1"></i>Próximo viaje')+'</strong>Pedido #'+e.id+'<br><small>'+escapeEnvio(e.fecha_envio||'Sin fecha')+' · '+normalizarEstado(e.estado).replace(/_/g,' ')+'</small></div>';
    });
    $('#queueViajes').html(h);
}

function esPedidoPrioritarioCliente(id){
    var cola=obtenerColaActiva();
    return cola.length>0 && cola[0].id===id;
}

// Cargar envíos.
function cargarEnvios() {
    $.ajax({
        type: "GET",
        url: "controlador/mis_envios_chofer.jsp",
        data: {tipo: 'listar', idchofer: idChofer},
        dataType: "json",
        success: function(data) {
            // Normalizar los nombres de estados de la BD para que la lógica JS
            // use siempre el mismo formato (ej.: "EN CURSO" -> "EN_CURSO").
            if (Array.isArray(data)) {
                data.forEach(function(envio) {
                    if (envio.estado) {
                        envio.estado = normalizarEstado(envio.estado);
                    }
                });
            }
            enviosData = data;
            renderColaChofer();
            aplicarFiltrosEnvios();
            buscarPedidoActivo(data);
        },
        error: function(xhr, status, error) {
            console.error("Error:", error);
            $("#listaEnvios").html('<div class="alert alert-danger">Error al cargar envíos</div>');
        }
    });
}

// Buscar pedido activo.
function buscarPedidoActivo(envios) {
    var cola = obtenerColaActiva();
    var pedido = cola.length ? cola[0] : null;
    if (!pedido) {
        idPedidoActivo = null; estadoPedidoActivo = null; ubicacionChofer = null;
        $('#btnAccionEnvio').hide();
        $('#enlaceChecklistActivo').hide();
        $('#tituloEstadoEnvio').text('Esperando pedido');
        $('#descripcionEstadoEnvio').text('No hay envíos activos');
        $('#estadoEnvioBadge').text('Sin viaje').removeClass().addClass('badge badge-secondary');
        return;
    }
    var cambioPedido = idPedidoActivo !== pedido.id;
    idPedidoActivo = pedido.id;
    $('#enlaceChecklistActivo').attr('href','checklist_carga.jsp?idpedido='+pedido.id).show();
    estadoPedidoActivo = pedido.estado;
    cargarCoordenadas(pedido);
    actualizarBoton(pedido.estado);
    $('#descripcionEstadoEnvio').append(' · Pedido #'+pedido.id+' · '+(pedido.fecha_envio||''));
    if (modoSimulacion) {
        var guardada = localStorage.getItem('fletex_posicion_' + idPedidoActivo);
        if (guardada) {
            try {
                var pos = JSON.parse(guardada);
                if (pos && isFinite(pos.lat) && isFinite(pos.lng)) {
                    ubicacionSimulada = {lat: parseFloat(pos.lat), lng: parseFloat(pos.lng)};
                    ubicacionChofer = {lat: ubicacionSimulada.lat, lng: ubicacionSimulada.lng};
                    actualizarTextoSimulacion();
                }
            } catch(e) {}
        }
        recuperarUbicacionSimulada();
    } else if (watchId === null && estadoPermisoGPS === 'granted' && !gpsAutoIntentado) {
        gpsAutoIntentado = true;
        iniciarGPS(true);
    } else if (watchId === null && estadoPermisoGPS !== 'granted') {
        if (estadoPermisoGPS !== 'bloqueado_http' && estadoPermisoGPS !== 'denied') {
            $("#estadoGPS").html('<span class="text-muted">Listo para iniciar</span>');
        }
    }
    if (ubicacionChofer) dibujarRutaChofer();
    if (cambioPedido) setTimeout(function(){ if (ubicacionChofer) dibujarRutaChofer(); }, 100);
}

// Cargar coordenadas.
function cargarCoordenadas(pedido) {
    if (pedido.origen_gps) {
        var partes = pedido.origen_gps.split(',');
        if (partes.length === 2) {
            origenCoords = [parseFloat(partes[0]), parseFloat(partes[1])];
        }
    }
    if (pedido.destino_gps) {
        var partes = pedido.destino_gps.split(',');
        if (partes.length === 2) {
            destinoCoords = [parseFloat(partes[0]), parseFloat(partes[1])];
        }
    }
}

// Actualizar botón según estado.
function actualizarBoton(estado) {
    var boton = $("#btnAccionEnvio");
    var titulo = $("#tituloEstadoEnvio");
    var descripcion = $("#descripcionEstadoEnvio");
    var badge = $("#estadoEnvioBadge");
    
    if (estado === 'ACEPTADO') {
        titulo.text('Pedido Aceptado');
        descripcion.text('Dirígete al origen para recoger el pedido');
        badge.text('Aceptado').removeClass().addClass('badge badge-warning');
        boton.html('<i class="fas fa-check"></i> Llegué al Origen').show();
        boton.attr('onclick', 'llegarOrigen()');
    } else if (estado === 'CONFIRMADO') {
        titulo.text('En el Origen');
        descripcion.text('Ya estás en el origen. Espera la hora acordada para iniciar.');
        badge.text('Confirmado').removeClass().addClass('badge badge-info');
        boton.html('<i class="fas fa-clock"></i> Iniciar Envío').show();
        boton.attr('onclick', 'iniciarEnvio()');
    } else if (estado === 'EN_CURSO') {
        titulo.text('En Camino');
        descripcion.text('Dirígete al destino');
        badge.text('En Curso').removeClass().addClass('badge badge-primary');
        boton.html('<i class="fas fa-flag-checkered"></i> Llegué al Destino').show();
        boton.attr('onclick', 'llegarDestino()');
    } else if (estado === 'EN_DESTINO') {
        titulo.text('En Destino');
        descripcion.text('Confirma la entrega para liberar este viaje de tu agenda. El pago lo verificará FLETEX.');
        badge.text('En Destino').removeClass().addClass('badge badge-success');
        boton.html('<i class="fas fa-check-double"></i> Finalizar entrega').show();
        boton.attr('onclick', 'finalizarEnvio()');
    } else {
        boton.hide();
    }
}

// Llegar al origen.
function llegarOrigen() {
    if (!idPedidoActivo) {
        alert('No hay pedido activo');
        return;
    }
    
    $.ajax({
        type: "POST",
        url: "controlador/mis_envios_chofer.jsp",
        data: {
            tipo: 'llegar_origen',
            idpedido: idPedidoActivo,
            idchofer: idChofer,
            lat: ubicacionChofer ? ubicacionChofer.lat : null,
            lng: ubicacionChofer ? ubicacionChofer.lng : null
        },
        dataType: "json",
        success: function(response) {
            if (response.estado === "ok") {
                alert('Llegaste al origen. Ahora inicia el envío.');
                estadoPedidoActivo = 'CONFIRMADO';
                for (var i = 0; i < enviosData.length; i++) { if (enviosData[i].id === idPedidoActivo) { enviosData[i].estado = 'CONFIRMADO'; break; } }
                // Cambiar botón para iniciar envío
                $("#btnAccionEnvio").html('<i class="fas fa-play"></i> Iniciar Envío').attr('onclick', 'iniciarEnvio()');
                $("#tituloEstadoEnvio").text('En el Origen');
                $("#descripcionEstadoEnvio").text('Inicia el envío al destino');
                $("#estadoEnvioBadge").text('En Origen').removeClass().addClass('badge badge-success');
            } else {
                alert('Error: ' + response.mensaje);
            }
        },
        error: function() {
            alert('Error al confirmar llegada');
        }
    });
}

// Iniciar envío.
function iniciarEnvio() {
    if (!idPedidoActivo) {
        alert('No hay pedido activo');
        return;
    }
    
    $.ajax({
        type: "POST",
        url: "controlador/mis_envios_chofer.jsp",
        data: {
            tipo: 'iniciar_envio',
            idpedido: idPedidoActivo,
            idchofer: idChofer
        },
        dataType: "json",
        success: function(response) {
            if (response.estado === "ok") {
                alert('Envío iniciado');

                // Actualizar inmediatamente el estado local para que el mapa
                // cambie de la ruta al origen a la ruta al destino.
                for (var i = 0; i < enviosData.length; i++) {
                    if (enviosData[i].id === idPedidoActivo) {
                        enviosData[i].estado = 'EN_CURSO';
                        break;
                    }
                }

                procesandoLlegadaDestino = false;
                estadoPedidoActivo = 'EN_CURSO';
                for (var i = 0; i < enviosData.length; i++) {
                    if (enviosData[i].id === idPedidoActivo) { enviosData[i].estado = 'EN_CURSO'; break; }
                }
                actualizarBoton('EN_CURSO');
                if (ubicacionChofer) { dibujarRutaChofer(); comprobarLlegadaDestino(); }
                setTimeout(cargarEnvios, 300);
            } else {
                if(response.requiere_checklist){window.location.href='checklist_carga.jsp?idpedido='+idPedidoActivo+'&fase='+encodeURIComponent(response.fase_checklist);return;}
                alert('Error: ' + response.mensaje);
            }
        },
        error: function() {
            alert('Error al iniciar envío');
        }
    });
}

// Llegar al destino.
function llegarDestino() {
    if (!idPedidoActivo) {
        alert('No hay pedido activo');
        return;
    }
    
    $.ajax({
        type: "POST",
        url: "controlador/mis_envios_chofer.jsp",
        data: {
            tipo: 'llegar_destino',
            idpedido: idPedidoActivo,
            idchofer: idChofer,
            lat: ubicacionChofer ? ubicacionChofer.lat : null,
            lng: ubicacionChofer ? ubicacionChofer.lng : null
        },
        dataType: "json",
        success: function(response) {
            if (response.estado === "ok") {
                alert('Llegaste al destino. Ahora confirma la entrega.');
                estadoPedidoActivo = 'EN_DESTINO';
                for (var i = 0; i < enviosData.length; i++) { if (enviosData[i].id === idPedidoActivo) { enviosData[i].estado = 'EN_DESTINO'; break; } }
                $("#btnAccionEnvio").html('<i class="fas fa-check-double"></i> Finalizar Envío').attr('onclick', 'finalizarEnvio()');
                $("#tituloEstadoEnvio").text('En Destino');
                $("#descripcionEstadoEnvio").text('Confirma la entrega. El pago será gestionado por FLETEX.');
                $("#estadoEnvioBadge").text('En Destino').removeClass().addClass('badge badge-success');
            } else {
                procesandoLlegadaDestino = false;
                alert('Error: ' + response.mensaje);
            }
        },
        error: function(xhr, status, error) {
            console.error('Error:', error);
            console.error('Respuesta:', xhr.responseText);
            alert('Error al confirmar llegada al destino');
        }
    });
}

// Finalizar envío.
function finalizarEnvio() {
    if (!idPedidoActivo) {
        alert('No hay pedido activo');
        return;
    }
    
    fletexConfirm('¿Confirmas que la entrega del pedido fue completada? Esto liberará el viaje de tu agenda. El pago será confirmado por FLETEX.', function() {
    $.ajax({
        type: "POST",
        url: "controlador/mis_envios_chofer.jsp",
        data: {
            tipo: 'finalizar_envio',
            idpedido: idPedidoActivo,
            idchofer: idChofer
        },
        dataType: "json",
        success: function(response) {
            if (response.estado === "ok") {
                alert(response.mensaje || 'Entrega finalizada');
                detenerGPS();
                cargarEnvios();
            } else {
                if(response.requiere_checklist){window.location.href='checklist_carga.jsp?idpedido='+idPedidoActivo+'&fase='+encodeURIComponent(response.fase_checklist);return;}
                alert('Error: ' + response.mensaje);
            }
        },
        error: function(xhr, status, error) {
            console.error('Error:', error);
            console.error('Respuesta:', xhr.responseText);
            alert('Error al finalizar envío');
        }
    });
    });
}

// Mostrar envíos.
function mostrarEnvios(envios) {
    if(envios.length===0){$('#listaEnvios').html('<div class="fx-empty"><i class="fas fa-route"></i><h5>No encontramos envíos</h5><div>Prueba cambiando los filtros o revisa las solicitudes disponibles.</div></div>');return;}
    var html='';
    envios.forEach(function(e){
        var est=normalizarEstado(e.estado), clase=est.toLowerCase(), historial=esEnvioHistorial(est);
        var prioritario=esPedidoPrioritarioCliente(e.id);
        var espera=esEstadoOperativo(est,e.entrega_finalizada===true) && !prioritario;
        html+='<div class="envio-card '+(espera?'fx-espera':'')+'" onclick="seleccionarPedido('+e.id+')">';
        html+='<div class="envio-header"><div class="envio-id">Envío #<span>'+e.id+'</span><div class="text-muted small font-weight-normal mt-1"><i class="far fa-calendar-alt mr-1"></i>'+escapeEnvio(e.fecha_envio||'Sin fecha')+'</div></div><div class="text-right">';
        if(prioritario) html+='<div class="mb-1"><span class="badge badge-warning"><i class="fas fa-play-circle mr-1"></i>VIAJE ACTUAL</span></div>';
        else if(espera) html+='<div class="mb-1"><span class="badge badge-light fx-wait-label"><i class="far fa-clock mr-1"></i>EN ESPERA</span></div>';
        html+='<span class="envio-estado '+clase+'">'+est.replace(/_/g,' ')+'</span></div></div>';
        html+=progresoEnvio(est);
        html+='<div class="envio-info"><div><i class="fas fa-user mr-1"></i><strong>Cliente</strong><br>'+escapeEnvio(e.cliente||'N/A')+'</div><div><i class="fas fa-map-marker-alt text-success mr-1"></i><strong>Origen</strong><br>'+escapeEnvio(e.origen||'N/A')+'</div><div><i class="fas fa-flag-checkered text-danger mr-1"></i><strong>Destino</strong><br>'+escapeEnvio(e.destino||'N/A')+'</div><div><i class="fas fa-wallet mr-1"></i><strong>Servicio</strong><br><span class="font-weight-bold" style="color:#D49A2A">Gs. '+formatNumber(e.precio||0)+'</span></div></div>';
        html+='<div class="envio-actions">';
        html+='<a class="btn btn-sm btn-outline-dark" href="checklist_carga.jsp?idpedido='+e.id+'" onclick="event.stopPropagation();"><i class="fas fa-tasks mr-1"></i>Checklist</a>';
        if(est==='PAGADO'||est==='CANCELADO') html+='<a class="btn btn-sm btn-outline-warning" href="gestiones_chofer.jsp" onclick="event.stopPropagation();">Revisiones / devoluciones</a>';
        if(prioritario) html+='<button class="btn btn-sm btn-dark" onclick="event.stopPropagation();seleccionarPedido('+e.id+')"><i class="fas fa-map-marker-alt mr-1"></i>Gestionar viaje actual</button>';
        else if(espera) html+='<button class="btn btn-sm btn-outline-secondary" disabled><i class="far fa-clock mr-1"></i>Espera al viaje anterior</button>';
        if(est==='EN_DESTINO' && e.entrega_finalizada===true) html+='<span class="badge badge-info p-2"><i class="fas fa-university mr-1"></i>Entrega finalizada · pago en gestión</span>';
        if(est==='PAGADO'){
            var estLiq=(e.estado_liquidacion||'').toUpperCase();
            var montoLiq=e.monto_liquidar||0;
            html+='<div class="w-100 mt-2 mb-2 p-3 rounded" style="background:#f8f8f8;border-left:4px solid #D49A2A">';
            html+='<div class="small text-muted">Pago de FLETEX por este envío</div>';
            html+='<div class="font-weight-bold" style="font-size:1.05rem">Tu liquidación (70%): <span style="color:#D49A2A">Gs. '+formatNumber(montoLiq)+'</span></div>';
            if(estLiq==='PAGADA') html+='<span class="badge badge-success mt-1"><i class="fas fa-check-circle mr-1"></i>FLETEX ya pagó esta liquidación</span>';
            else if(estLiq==='ANULADA') html+='<span class="badge badge-secondary mt-1"><i class="fas fa-ban mr-1"></i>Liquidación anulada por ajuste de facturación</span>';
            else html+='<span class="badge badge-warning mt-1"><i class="far fa-clock mr-1"></i>Pago de FLETEX pendiente</span>';
            html+='</div>';
            if(e.chofer_califico===true) html+='<button class="btn btn-sm btn-outline-success" disabled><i class="fas fa-check mr-1"></i>Cliente calificado</button> ';
            else html+='<button class="btn btn-sm btn-warning" onclick="event.stopPropagation();mostrarModalCalificacion('+e.id+')"><i class="fas fa-star mr-1"></i>Calificar cliente</button> ';
            html+='<button class="btn btn-sm btn-outline-secondary" onclick="event.stopPropagation();window.open(\'controlador/liquidacion_servicio.jsp?idpedido='+e.id+'\',\'_blank\')"><i class="fas fa-file-invoice-dollar mr-1"></i>Ver liquidación</button>';
        }
        html+='</div></div>';
    });
    $('#listaEnvios').html(html);
}

// Seleccionar pedido.
function seleccionarPedido(idPedido) {
    var seleccionado=null;
    for(var i=0;i<enviosData.length;i++){ if(enviosData[i].id===idPedido){seleccionado=enviosData[i];break;} }
    if(!seleccionado) return;
    var estadoSeleccionado=normalizarEstado(seleccionado.estado);
    if(esEstadoOperativo(estadoSeleccionado,seleccionado.entrega_finalizada===true) && !esPedidoPrioritarioCliente(idPedido)){
        alert('Este pedido está programado para después. Primero debes completar el viaje actual de tu agenda.');
        return;
    }
    idPedidoActivo = idPedido;
    cargarCoordenadas(seleccionado);
    actualizarBoton(seleccionado.estado);
    if (estadoSeleccionado !== 'PAGADO' && estadoSeleccionado !== 'CANCELADO' && !(estadoSeleccionado==='EN_DESTINO' && seleccionado.entrega_finalizada===true)) {
        if (watchId === null && !modoSimulacion) iniciarGPS(false);
        if (ubicacionChofer) dibujarRutaChofer();
    }
}

// Modo simulación gps.
function prepararInterfazSimulacion() {
    if (watchId !== null && navigator.geolocation) {
        navigator.geolocation.clearWatch(watchId);
        watchId = null;
    }
    modoSimulacion = true;
    localStorage.setItem('fletex_modo_simulacion', '1');
    $("#btnModoSimulacion").removeClass('btn-warning').addClass('btn-success')
        .html('<i class="fas fa-check"></i> Desactivar simulaci\xf3n');
    $("#estadoSimulacion").show();
    $("#estadoGPS").html('<span class="text-warning">Simulaci\xf3n GPS activa</span>');
    $("#btnIniciarGPS").hide();
    $("#btnDetenerGPS").hide();
}

function activarModoSimulacion() {
    if (!modoSimulacion) {
        prepararInterfazSimulacion();
        recuperarUbicacionSimulada();
    } else {
        modoSimulacion = false;
        localStorage.removeItem('fletex_modo_simulacion');
        $("#btnModoSimulacion").removeClass('btn-success').addClass('btn-warning')
            .html('<i class="fas fa-vial"></i> Activar simulaci\xf3n');
        $("#estadoSimulacion").hide();
        $("#estadoGPS").html('<span class="text-muted">GPS inactivo</span>');
        $("#btnIniciarGPS").show();
        $("#btnDetenerGPS").hide();
        iniciarGPS();
    }
}

function recuperarUbicacionSimulada() {
    if (!idPedidoActivo) return;
    $.ajax({
        type: 'GET',
        url: 'controlador/ubicacion_chofer.jsp',
        data: {tipo: 'obtener_ubicacion', idpedido: idPedidoActivo},
        dataType: 'json',
        cache: false,
        success: function(data) {
            if (modoSimulacion && data.estado === 'ok' && data.lat != null && data.lng != null) {
                var guardada = localStorage.getItem('fletex_posicion_' + idPedidoActivo);
                if (!guardada) {
                    ubicacionSimulada = {lat: parseFloat(data.lat), lng: parseFloat(data.lng)};
                    ubicacionChofer = {lat: ubicacionSimulada.lat, lng: ubicacionSimulada.lng};
                    localStorage.setItem('fletex_posicion_' + idPedidoActivo, JSON.stringify(ubicacionSimulada));
                }
                actualizarTextoSimulacion();
                if (ubicacionChofer) dibujarRutaChofer();
            }
        }
    });
}

function actualizarTextoSimulacion() {
    if (!ubicacionSimulada) return;
    $("#posicionSimuladaTexto").html(
        ' &nbsp; Posición: <strong>' + ubicacionSimulada.lat.toFixed(6) +
        ', ' + ubicacionSimulada.lng.toFixed(6) + '</strong>'
    );
}

function actualizarUbicacionServidor() {
    if (!modoSimulacion || !ubicacionChofer || !idPedidoActivo) return;

    $.ajax({
        type: 'POST',
        url: 'controlador/ubicacion_chofer.jsp',
        data: {
            tipo: 'actualizar_ubicacion',
            idpedido: idPedidoActivo,
            idchofer: idChofer,
            lat: ubicacionChofer.lat,
            lng: ubicacionChofer.lng,
            nombreChofer: nombreChofer
        },
        dataType: 'json'
    });
}

// Iniciar mapa.
function iniciarMapaChofer() {
    if (mapaChofer) { 
        mapaChofer.remove(); 
        mapaChofer = null; 
    }
    mapaChofer = L.map('mapaChofer').setView([-25.2637, -57.5759], 13);
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
        maxZoom: 19,
        attribution: '&copy; OpenStreetMap'
    }).addTo(mapaChofer);

    // En modo simulación, cada clic del usuario mueve el camión a ese punto.
    mapaChofer.on('click', function(e) {
        if (!modoSimulacion) return;

        if (!idPedidoActivo) {
            alert('Primero debes tener un pedido activo.');
            return;
        }

        ubicacionSimulada = {lat: e.latlng.lat, lng: e.latlng.lng};
        ubicacionChofer = {lat: e.latlng.lat, lng: e.latlng.lng};
        localStorage.setItem('fletex_posicion_' + idPedidoActivo, JSON.stringify(ubicacionSimulada));
        actualizarTextoSimulacion();
        mostrarPosicionGPSEnMapa();
        actualizarUbicacionServidor();
        dibujarRutaChofer();
        comprobarLlegadaDestino();
    });
}

// Gps real.
function contextoSeguroParaGPS() {
    var host = (window.location.hostname || '').toLowerCase();
    return window.isSecureContext === true || host === 'localhost' || host === '127.0.0.1' || host === '::1';
}

function verificarDisponibilidadGPS() {
    if (modoSimulacion) return;

    if (!contextoSeguroParaGPS()) {
        estadoPermisoGPS = 'bloqueado_http';
        $("#estadoGPS").html('<span class="text-danger">GPS bloqueado por HTTP</span>');
        $("#detalleGPS").html('<span class="text-danger">El GPS real del navegador requiere HTTPS o abrir FLETEX desde localhost. La simulación sigue disponible.</span>');
        $("#btnIniciarGPS").prop('disabled', true).attr('title', 'Use HTTPS o localhost para habilitar la ubicación real');
        return;
    }

    if (!navigator.geolocation) {
        estadoPermisoGPS = 'no_soportado';
        $("#estadoGPS").html('<span class="text-danger">GPS no disponible</span>');
        $("#detalleGPS").text('Este navegador no ofrece geolocalización.');
        $("#btnIniciarGPS").prop('disabled', true);
        return;
    }

    $("#btnIniciarGPS").prop('disabled', false);

    if (navigator.permissions && navigator.permissions.query) {
        navigator.permissions.query({name: 'geolocation'}).then(function(resultado) {
            estadoPermisoGPS = resultado.state;
            actualizarEstadoPermisoGPS(resultado.state);
            resultado.onchange = function() {
                estadoPermisoGPS = resultado.state;
                gpsAutoIntentado = false;
                actualizarEstadoPermisoGPS(resultado.state);
                if (resultado.state === 'granted' && idPedidoActivo && !modoSimulacion && watchId === null) {
                    iniciarGPS(true);
                }
            };
        }).catch(function() {
            estadoPermisoGPS = 'desconocido';
            $("#estadoGPS").html('<span class="text-muted">GPS listo</span>');
            $("#detalleGPS").text('Pulsa Iniciar GPS para permitir el acceso a tu ubicación.');
        });
    } else {
        estadoPermisoGPS = 'desconocido';
        $("#estadoGPS").html('<span class="text-muted">GPS listo</span>');
        $("#detalleGPS").text('Pulsa Iniciar GPS para permitir el acceso a tu ubicación.');
    }
}

function actualizarEstadoPermisoGPS(estado) {
    if (modoSimulacion) return;
    if (estado === 'granted') {
        $("#estadoGPS").html('<span class="text-success">GPS autorizado</span>');
        $("#detalleGPS").text('Permiso de ubicación concedido.');
    } else if (estado === 'denied') {
        $("#estadoGPS").html('<span class="text-danger">Permiso de ubicación denegado</span>');
        $("#detalleGPS").html('Habilita <strong>Ubicación</strong> desde el candado o permisos del navegador y vuelve a pulsar Iniciar GPS.');
    } else {
        $("#estadoGPS").html('<span class="text-muted">GPS listo</span>');
        $("#detalleGPS").text('Pulsa Iniciar GPS y acepta el permiso de ubicación del navegador.');
    }
}

function mensajeErrorGPS(error) {
    if (!error) return 'No fue posible obtener la ubicación.';
    if (error.code === 1) return 'Permiso de ubicación denegado. Habilita la ubicación para este sitio desde los permisos del navegador.';
    if (error.code === 2) return 'No se pudo determinar tu ubicación. Comprueba que el GPS o los servicios de ubicación del dispositivo estén activados.';
    if (error.code === 3) return 'El GPS tardó demasiado en responder. Intenta nuevamente o colócate en un lugar con mejor señal.';
    return error.message || 'No fue posible obtener la ubicación.';
}

function manejarErrorGPS(error, mostrarAlerta) {
    var mensaje = mensajeErrorGPS(error);
    if (error && error.code === 1) estadoPermisoGPS = 'denied';
    $("#estadoGPS").html('<span class="text-danger">Error GPS</span>');
    $("#detalleGPS").text(mensaje);
    if (watchId === null || (error && error.code === 1)) {
        $("#btnIniciarGPS").show();
        $("#btnDetenerGPS").hide();
    }
    if (mostrarAlerta) alert(mensaje);
}

function mostrarPosicionGPSEnMapa() {
    if (!mapaChofer || !ubicacionChofer) return;
    if (marcadorChoferMapa) {
        marcadorChoferMapa.setLatLng([ubicacionChofer.lat, ubicacionChofer.lng]);
    } else {
        marcadorChoferMapa = L.marker([ubicacionChofer.lat, ubicacionChofer.lng], {icon: iconoChofer, zIndexOffset: 1000})
            .addTo(mapaChofer).bindPopup('Tu ubicación actual');
    }
    if (!idPedidoActivo) mapaChofer.setView([ubicacionChofer.lat, ubicacionChofer.lng], 16);
}

function enviarUbicacionRealServidor() {
    if (modoSimulacion || !ubicacionChofer || !idPedidoActivo) return;
    $.ajax({
        type: 'POST',
        url: 'controlador/ubicacion_chofer.jsp',
        data: {
            tipo: 'actualizar_ubicacion',
            idpedido: idPedidoActivo,
            idchofer: idChofer,
            lat: ubicacionChofer.lat,
            lng: ubicacionChofer.lng,
            nombreChofer: nombreChofer
        },
        dataType: 'json',
        cache: false,
        error: function(xhr) {
            console.warn('No se pudo compartir la ubicación con FLETEX.', xhr.responseText || '');
        }
    });
}

function aplicarPosicionGPS(posicion) {
    if (modoSimulacion || !posicion || !posicion.coords) return;

    var lat = parseFloat(posicion.coords.latitude);
    var lng = parseFloat(posicion.coords.longitude);
    if (!isFinite(lat) || !isFinite(lng)) return;

    ubicacionChofer = {lat: lat, lng: lng};
    estadoPermisoGPS = 'granted';
    var precision = isFinite(posicion.coords.accuracy) ? Math.round(posicion.coords.accuracy) : null;

    $("#estadoGPS").html('<span class="text-success">GPS activo</span>');
    $("#detalleGPS").html(
        '<span class="text-success">Ubicación: ' + lat.toFixed(6) + ', ' + lng.toFixed(6) +
        (precision !== null ? ' · precisión ±' + precision + ' m' : '') + '</span>'
    );
    $("#btnIniciarGPS").hide();
    $("#btnDetenerGPS").show();

    mostrarPosicionGPSEnMapa();
    enviarUbicacionRealServidor();
    if (idPedidoActivo) dibujarRutaChofer();
    comprobarLlegadaDestino();
}

function iniciarWatchGPS() {
    if (watchId !== null || !navigator.geolocation || modoSimulacion) return;
    watchId = navigator.geolocation.watchPosition(
        aplicarPosicionGPS,
        function(error) { manejarErrorGPS(error, false); },
        {enableHighAccuracy: true, timeout: 30000, maximumAge: 3000}
    );
}

function iniciarGPS(automatico) {
    automatico = automatico === true;
    ultimoInicioGPSAutomatico = automatico;

    if (modoSimulacion) {
        if (!automatico) alert('Desactiva primero el modo simulación para usar el GPS real.');
        return;
    }
    if (!contextoSeguroParaGPS()) {
        verificarDisponibilidadGPS();
        if (!automatico) alert('El GPS real está bloqueado porque FLETEX se abrió mediante HTTP. Usa HTTPS o abre el sistema desde localhost.');
        return;
    }
    if (!navigator.geolocation) {
        verificarDisponibilidadGPS();
        if (!automatico) alert('Tu navegador no soporta geolocalización.');
        return;
    }
    if (watchId !== null) return;

    $("#estadoGPS").html('<span class="text-warning"><i class="fas fa-spinner fa-spin mr-1"></i>Buscando ubicación...</span>');
    $("#detalleGPS").text('Esperando una posición precisa del dispositivo.');
    $("#btnIniciarGPS").hide();
    $("#btnDetenerGPS").show();

    navigator.geolocation.getCurrentPosition(
        function(posicion) {
            aplicarPosicionGPS(posicion);
            iniciarWatchGPS();
        },
        function(error) {
            manejarErrorGPS(error, !automatico);
            // Si solo fue un timeout o ubicación temporalmente no disponible,
            // dejamos un watch activo para que pueda recuperarse cuando haya señal.
            if (!error || error.code !== 1) iniciarWatchGPS();
        },
        {enableHighAccuracy: true, timeout: 20000, maximumAge: 0}
    );
}

// Comprobar llegada automatica al destino.
function comprobarLlegadaDestino() {
    if (!idPedidoActivo || !ubicacionChofer || procesandoLlegadaDestino) return;

    var pedido = null;
    for (var i = 0; i < enviosData.length; i++) {
        if (enviosData[i].id === idPedidoActivo) { pedido = enviosData[i]; break; }
    }
    if (!pedido || normalizarEstado(pedido.estado) !== 'EN_CURSO' || !destinoCoords) return;

    var R = 6371;
    var dLat = (destinoCoords[0] - ubicacionChofer.lat) * Math.PI / 180;
    var dLng = (destinoCoords[1] - ubicacionChofer.lng) * Math.PI / 180;
    var a = Math.sin(dLat / 2) * Math.sin(dLat / 2) +
            Math.cos(ubicacionChofer.lat * Math.PI / 180) *
            Math.cos(destinoCoords[0] * Math.PI / 180) *
            Math.sin(dLng / 2) * Math.sin(dLng / 2);
    var distancia = R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));

    if (distancia <= 0.5) {
        procesandoLlegadaDestino = true;
        llegarDestino();
    }
}

// Dibujar ruta del chofer.
function dibujarRutaChofer() {
    var solicitudActual = ++numeroSolicitudRuta;
    if (!mapaChofer || !ubicacionChofer || !idPedidoActivo) return;

    var pedido = null;
    for (var i = 0; i < enviosData.length; i++) {
        if (enviosData[i].id === idPedidoActivo) { pedido = enviosData[i]; break; }
    }
    if (!pedido) return;

    var objetivo = null;
    var nombreObjetivo = '';

    var estadoRuta = estadoPedidoActivo || pedido.estado;
    if (normalizarEstado(estadoRuta) === 'ACEPTADO' || normalizarEstado(estadoRuta) === 'CONFIRMADO') {
        objetivo = origenCoords;
        nombreObjetivo = 'Punto de origen';
    } else if (normalizarEstado(estadoRuta) === 'EN_CURSO' || normalizarEstado(estadoRuta) === 'EN_DESTINO') {
        objetivo = destinoCoords;
        nombreObjetivo = 'Punto destino';
    }

    if (!objetivo || isNaN(objetivo[0]) || isNaN(objetivo[1])) return;

    var url = 'https://router.project-osrm.org/route/v1/driving/' +
        ubicacionChofer.lng + ',' + ubicacionChofer.lat + ';' +
        objetivo[1] + ',' + objetivo[0] + '?overview=full&geometries=geojson';

    $.ajax({ url: url, dataType: 'json', timeout: 10000, success: function(data) {
        if (solicitudActual !== numeroSolicitudRuta) return;
        if (!data.routes || !data.routes.length) return;
        var coords = data.routes[0].geometry.coordinates.map(function(c) { return [c[1], c[0]]; });
        if (rutaPolyline) mapaChofer.removeLayer(rutaPolyline);
        rutaPolyline = L.polyline(coords, {weight: 5, opacity: 0.8}).addTo(mapaChofer);

        if (marcadorChoferMapa) mapaChofer.removeLayer(marcadorChoferMapa);
        marcadorChoferMapa = L.marker([ubicacionChofer.lat, ubicacionChofer.lng], {icon: iconoChofer, zIndexOffset: 1000}).addTo(mapaChofer).bindPopup('Tu ubicación');
        if (marcadorDestinoMapa) mapaChofer.removeLayer(marcadorDestinoMapa);
        marcadorDestinoMapa = L.marker(objetivo).addTo(mapaChofer).bindPopup(nombreObjetivo);

        mapaChofer.fitBounds(rutaPolyline.getBounds(), {padding: [30, 30]});
        $('#distanciaRestante').text((data.routes[0].distance / 1000).toFixed(2) + ' km');
        $('#tiempoRestante').text(Math.max(1, Math.round(data.routes[0].duration / 60)) + ' min');
    }});
}

// Los botones de la interfaz usan estos nombres.
function iniciarSeguimientoGPS() {
    if (modoSimulacion) {
        alert('Desactiva primero el modo simulación para usar el GPS real.');
        return;
    }
    iniciarGPS(false);
}

function detenerSeguimientoGPS() {
    detenerGPS();
}

// Detener gps.
function detenerGPS() {
    if (watchId !== null && navigator.geolocation) {
        navigator.geolocation.clearWatch(watchId);
        watchId = null;
    }
    gpsAutoIntentado = false;
    if (!modoSimulacion) {
        $("#estadoGPS").html('<span class="text-muted">GPS detenido</span>');
        $("#detalleGPS").text('El seguimiento de ubicación está detenido.');
        $("#btnIniciarGPS").show();
        $("#btnDetenerGPS").hide();
    }
}

// Mostrar modal calificación.
function mostrarModalCalificacion(idPedido) {
    idPedidoCalificacionChofer = idPedido;
    calificacionSeleccionadaChofer = 0;
    $('.rating-stars i').removeClass('active');
    $('#modalCalificacionChofer').modal('show');
}

// Seleccionar estrella.
function seleccionarEstrellaChofer(valor) {
    calificacionSeleccionadaChofer = valor;
    $('.rating-stars i').removeClass('active');
    $('.rating-stars i').each(function() {
        if ($(this).data('value') <= valor) { 
            $(this).addClass('active'); 
        }
    });
}

// Enviar calificación.
function enviarCalificacionChofer() {
    if (calificacionSeleccionadaChofer === 0) {
        alert('Selecciona una puntuación');
        return;
    }
    
    var comentario = $("#comentarioCalificacionChofer").val().trim();
    
    $.ajax({
        type: "POST",
        url: "controlador/calificaciones.jsp",
        data: {
            tipo: 'guardar_calificacion',
            idpedido: idPedidoCalificacionChofer,
            puntuacion: calificacionSeleccionadaChofer,
            comentario: comentario,
            tipo_calificador: 'chofer'
        },
        dataType: "json",
        success: function(response) {
            if (response.estado === "ok") {
                alert('Calificación enviada');
                $('#modalCalificacionChofer').modal('hide');
                $('#comentarioCalificacionChofer').val('');
                cargarEnvios();
            }
        }
    });
}

function formatNumber(num) {
    if (!num) return '0';
    return num.toString().replace(/\B(?=(\d{3})+(?!\d))/g, ".");
}
</script>

<%@include file="footer.jsp"%>
