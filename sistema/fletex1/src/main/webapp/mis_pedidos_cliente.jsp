<%@page pageEncoding="UTF-8"%>
<%@page import="java.sql.Statement"%>
<%@page import="java.sql.ResultSet"%>
<%@ include file="header.jsp"%>
<%@ include file="controlador/conexion.jsp"%>

<%
    HttpSession sesionActual = request.getSession(false);
    int idCliente = 0;
    String nombreCliente = "";
    
    if (sesionActual != null && sesionActual.getAttribute("id") != null) {
        idCliente = Integer.parseInt(sesionActual.getAttribute("id").toString());
        Statement st = conn.createStatement();
        ResultSet rs = st.executeQuery("SELECT nombre, apellido FROM usuarios WHERE id_usuario = " + idCliente);
        if (rs.next()) {
            nombreCliente = rs.getString("nombre") + " " + rs.getString("apellido");
        }
        rs.close();
        st.close();
        if (conn != null && !conn.isClosed()) conn.close();
    } else {
        if (conn != null && !conn.isClosed()) conn.close();
        response.sendRedirect("login.jsp");
        return;
    }
%>

<link rel="stylesheet" href="css/profile-shipments.css">
<div class="content-wrapper">
  <div class="content pt-4">
    <div class="container-fluid">
      <div class="fx-page-head">
        <div class="row align-items-center">
          <div class="col-lg-8"><h1><i class="fas fa-box-open mr-2"></i>Mis envíos</h1><p>Consulta tus pedidos activos, revisa el historial y sigue en tiempo real al chofer cuando haya un servicio en curso.</p></div>
          <div class="col-lg-4 text-lg-right head-action"><a href="vistacabeceradetalle.jsp" class="btn btn-warning font-weight-bold"><i class="fas fa-plus-circle mr-1"></i> Nuevo pedido</a></div>
        </div>
      </div>

      <div class="fx-toolbar">
        <div class="fx-tabs">
          <button type="button" class="fx-tab active" data-tab="activos" onclick="cambiarTabPedidos('activos',this)">Activos <span class="count" id="countActivos">0</span></button>
          <button type="button" class="fx-tab" data-tab="historial" onclick="cambiarTabPedidos('historial',this)">Historial <span class="count" id="countHistorial">0</span></button>
          <button type="button" class="fx-tab" data-tab="todos" onclick="cambiarTabPedidos('todos',this)">Todos <span class="count" id="countTodos">0</span></button>
        </div>
        <div class="row">
          <div class="col-lg-4 col-md-6 mb-2"><label class="fx-filter-label">Buscar</label><div class="fx-input-wrap"><i class="fas fa-search"></i><input id="filtroBusqueda" class="form-control" placeholder="Pedido, origen, destino o chofer" oninput="aplicarFiltrosPedidos()"></div></div>
          <div class="col-lg-2 col-md-6 mb-2"><label class="fx-filter-label">Estado</label><select class="form-control" id="filtroEstado" onchange="aplicarFiltrosPedidos()"><option value="todos">Todos</option><option value="PENDIENTE">Pendiente</option><option value="SOLICITADO">Solicitado</option><option value="ACEPTADO">Aceptado</option><option value="CONFIRMADO">En origen</option><option value="EN_CURSO">En curso</option><option value="EN_DESTINO">En destino</option><option value="PAGADO">Pagado</option><option value="CANCELADO">Cancelado</option></select></div>
          <div class="col-lg-2 col-md-4 mb-2"><label class="fx-filter-label">Desde</label><input type="date" id="filtroDesde" class="form-control" onchange="aplicarFiltrosPedidos()"></div>
          <div class="col-lg-2 col-md-4 mb-2"><label class="fx-filter-label">Hasta</label><input type="date" id="filtroHasta" class="form-control" onchange="aplicarFiltrosPedidos()"></div>
          <div class="col-lg-2 col-md-4 mb-2"><label class="fx-filter-label">Filtros</label><button type="button" class="btn btn-outline-secondary btn-block fx-clear" onclick="limpiarFiltrosPedidos()"><i class="fas fa-undo mr-1"></i> Limpiar</button></div>
        </div>
      </div>

      <div class="fx-list-summary"><span>Mostrando <strong id="totalPedidos">0</strong> pedidos</span><span><i class="fas fa-sync-alt mr-1"></i>La lista se actualiza automáticamente</span></div>
      <div id="listaPedidos"><div class="fx-empty"><i class="fas fa-spinner fa-pulse"></i><div>Cargando tus pedidos...</div></div></div>

      <div class="card fx-map-card mt-4">
        <div class="card-header"><h3 class="card-title font-weight-bold"><i class="fas fa-map-marked-alt mr-2" style="color:#D49A2A"></i>Seguimiento en tiempo real</h3><span class="float-right" id="estadoChoferCliente"><span class="badge badge-secondary">Sin seguimiento</span></span></div>
        <div class="card-body">
          <div id="mapaCliente" style="height:450px;width:100%;"></div>
          <div class="row mt-3">
            <div class="col-md-4 mb-2"><div class="text-muted small">Distancia restante</div><strong id="distanciaCliente">-</strong></div>
            <div class="col-md-4 mb-2"><div class="text-muted small">Tiempo estimado</div><strong id="tiempoCliente">-</strong></div>
            <div class="col-md-4 text-md-right"><button class="btn btn-success" id="btnConfirmarEntregaCliente" onclick="confirmarEntregaCliente()" style="display:none"><i class="fas fa-check-double"></i> Confirmar entrega</button><span id="estadoPedidoCliente" class="ml-2"></span></div>
          </div>
        </div>
      </div>
    </div>
  </div>
</div>

<!-- Modal cancelar pedido. -->
<div class="modal fade" id="modalCancelarPedidoCliente" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content">
            <div class="modal-header bg-danger text-white">
                <h5 class="modal-title"><i class="fas fa-exclamation-triangle"></i> Cancelar Pedido #<span id="cancelarIdPedidoCliente"></span></h5>
                <button type="button" class="close text-white" data-dismiss="modal"><span>&times;</span></button>
            </div>
            <div class="modal-body">
                <div class="alert alert-warning"><i class="fas fa-info-circle"></i> ¿Está seguro que desea cancelar este pedido?</div>
                <div class="form-group">
                    <label>Motivo <span class="text-danger">*</span></label>
                    <textarea class="form-control" id="motivoCancelacionCliente" rows="3" placeholder="Ej: Ya no necesito el servicio..."></textarea>
                </div>
                <div id="mensajeCancelarCliente"></div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-secondary" data-dismiss="modal"><i class="fas fa-times"></i> Volver</button>
                <button type="button" class="btn btn-danger" onclick="confirmarCancelarCliente()"><i class="fas fa-trash"></i> Confirmar</button>
            </div>
        </div>
    </div>
</div>

<!-- Modal calificación cliente. -->
<div class="modal fade" id="modalCalificacionCliente" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content">
            <div class="modal-header bg-warning">
                <h5 class="modal-title"><i class="fas fa-star" style="color: #D49A2A;"></i> Calificar al chofer</h5>
                <button type="button" class="close" data-dismiss="modal"><span>&times;</span></button>
            </div>
            <div class="modal-body text-center">
                <p>¿Cómo calificas al chofer?</p>
                <div class="rating-stars">
                    <i class="fas fa-star" data-value="1" onclick="seleccionarEstrellaCliente(1)"></i>
                    <i class="fas fa-star" data-value="2" onclick="seleccionarEstrellaCliente(2)"></i>
                    <i class="fas fa-star" data-value="3" onclick="seleccionarEstrellaCliente(3)"></i>
                    <i class="fas fa-star" data-value="4" onclick="seleccionarEstrellaCliente(4)"></i>
                    <i class="fas fa-star" data-value="5" onclick="seleccionarEstrellaCliente(5)"></i>
                </div>
                <p id="textoCalificacionCliente" class="text-muted mt-2">Selecciona una puntuación</p>
                <div class="form-group mt-3">
                    <label>Comentario (opcional)</label>
                    <textarea class="form-control" id="comentarioCalificacionCliente" rows="3" placeholder="¿Cómo fue tu experiencia con el chofer?"></textarea>
                </div>
                <div id="mensajeCalificacionCliente"></div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-secondary" data-dismiss="modal">Cancelar</button>
                <button type="button" class="btn btn-primary" onclick="enviarCalificacionCliente()"><i class="fas fa-save"></i> Enviar</button>
            </div>
        </div>
    </div>
</div>

<style>
    .pedido-card-cliente {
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
    .pedido-card-cliente:hover { box-shadow: 0 4px 16px rgba(0,0,0,0.1); transform: translateX(4px); }
    .pedido-card-cliente .pedido-header {
        display: flex;
        justify-content: space-between;
        align-items: center;
        flex-wrap: wrap;
        gap: 8px;
    }
    .pedido-card-cliente .pedido-id { font-weight: 700; font-size: 1rem; color: #1A1A1A; }
    .pedido-card-cliente .pedido-id span { color: #D49A2A; }
    .pedido-card-cliente .pedido-estado {
        padding: 4px 12px;
        border-radius: 20px;
        font-size: 0.7rem;
        font-weight: 600;
        text-transform: uppercase;
    }
    .pedido-estado.pendiente { background: #ffc107; color: #333; }
    .pedido-estado.solicitado { background: #17a2b8; color: #fff; }
    .pedido-estado.aceptado { background: #007bff; color: #fff; }
    .pedido-estado.confirmado { background: #17a2b8; color: #fff; }
    .pedido-estado.en_destino { background: #20a86b; color: #fff; }
    .pedido-estado.en_curso { background: #6f42c1; color: #fff; }
    .pedido-estado.pagado { background: #28a745; color: #fff; }
    .pedido-estado.cancelado { background: #dc3545; color: #fff; }
    .pedido-card-cliente .pedido-info {
        display: grid;
        grid-template-columns: repeat(auto-fit, minmax(150px, 1fr));
        gap: 8px;
        margin-top: 8px;
        font-size: 0.85rem;
        color: #888;
    }
    .pedido-card-cliente .pedido-info i { color: #D49A2A; width: 18px; margin-right: 4px; }
    .pedido-card-cliente .pedido-precio { font-weight: 700; color: #D49A2A; font-size: 1.1rem; }
    .pedido-card-cliente .pedido-actions {
        margin-top: 12px;
        border-top: 1px solid rgba(0,0,0,0.05);
        padding-top: 12px;
        display: flex;
        gap: 8px;
        flex-wrap: wrap;
    }
    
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
        .pedido-card-cliente .pedido-info { grid-template-columns: 1fr; }
        .pedido-card-cliente .pedido-actions { flex-direction: column; }
        .pedido-card-cliente .pedido-actions .btn { width: 100%; }
    }
</style>

<script>
var pedidosData = [];
var mapaCliente = null;
var idCliente = <%= idCliente %>;
var nombreCliente = "<%= nombreCliente %>";
var intervaloActualizacion = null;
var idPedidoSeguimiento = null;
var rutaCliente = null;
var numeroSolicitudRutaCliente = 0;
var marcadorChoferCliente = null;
var marcadorDestinoCliente = null;
var calificacionSeleccionadaCliente = 0;
var idPedidoCalificacionCliente = 0;
var origenCoordsCliente = null;
var destinoCoordsCliente = null;

$(document).ready(function() {
    iniciarMapaCliente();
    cargarPedidos();
    setInterval(function() { cargarPedidos(); }, 3000);
});

// Normalizar estados.
function normalizarEstado(estado) {
    return String(estado || '').trim().toUpperCase().replace(/\s+/g, '_');
}

// Cargar pedidos.
function cargarPedidos() {
    $.ajax({
        type: "GET",
        url: "controlador/mis_pedidos_cliente.jsp",
        data: {tipo: 'listar', idcliente: idCliente},
        dataType: "json",
        success: function(data) {
            if (!Array.isArray(data)) {
                var msg = data && data.mensaje ? data.mensaje : 'No se pudieron cargar los pedidos';
                $("#listaPedidos").html('<div class="alert alert-danger">' + escapeHtml(msg) + '</div>');
                return;
            }
            data.forEach(function(p){ p.estado = normalizarEstado(p.estado); });
            pedidosData = data;
            aplicarFiltrosPedidos();
            verificarPedidoActivo(pedidosData);
        },
        error: function(xhr) {
            $("#listaPedidos").html('<div class="alert alert-danger text-center">Error al cargar los pedidos</div>');
        }
    });
}

var tabPedidosActual = 'activos';
function cambiarTabPedidos(tab, btn) { tabPedidosActual = tab; $('.fx-tab').removeClass('active'); $(btn).addClass('active'); aplicarFiltrosPedidos(); }
function esPedidoHistorial(estado){ estado=normalizarEstado(estado); return estado==='PAGADO'||estado==='CANCELADO'; }
function aplicarFiltrosPedidos(){
    var q=String($('#filtroBusqueda').val()||'').trim().toLowerCase();
    var estado=$('#filtroEstado').val()||'todos', desde=$('#filtroDesde').val()||'', hasta=$('#filtroHasta').val()||'';
    var activos=pedidosData.filter(function(p){return !esPedidoHistorial(p.estado);}).length;
    var hist=pedidosData.filter(function(p){return esPedidoHistorial(p.estado);}).length;
    $('#countActivos').text(activos); $('#countHistorial').text(hist); $('#countTodos').text(pedidosData.length);
    var filtrados=pedidosData.filter(function(p){
       if(tabPedidosActual==='activos' && esPedidoHistorial(p.estado)) return false;
       if(tabPedidosActual==='historial' && !esPedidoHistorial(p.estado)) return false;
       if(estado!=='todos' && normalizarEstado(p.estado)!==estado) return false;
       if(desde && p.fecha_iso && p.fecha_iso<desde) return false;
       if(hasta && p.fecha_iso && p.fecha_iso>hasta) return false;
       if(q){var texto=[p.id,p.origen,p.destino,p.chofer,p.estado].join(' ').toLowerCase(); if(texto.indexOf(q)===-1) return false;}
       return true;
    });
    mostrarPedidos(filtrados); $('#totalPedidos').text(filtrados.length);
}
function limpiarFiltrosPedidos(){ $('#filtroBusqueda').val('');$('#filtroEstado').val('todos');$('#filtroDesde').val('');$('#filtroHasta').val('');aplicarFiltrosPedidos(); }
function escapeHtml(v){ return String(v==null?'':v).replace(/[&<>"']/g,function(c){return {'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#039;'}[c];}); }
function progresoPedido(estado){
  var e=normalizarEstado(estado), pasos=['SOLICITADO','ACEPTADO','CONFIRMADO','EN_CURSO','EN_DESTINO','PAGADO'], labels=['Solicitado','Chofer','Origen','En curso','Destino','Pagado'];
  if(e==='PENDIENTE') e='SOLICITADO'; if(e==='CANCELADO') return '<div class="mt-3 text-danger small font-weight-bold"><i class="fas fa-ban mr-1"></i>Pedido cancelado</div>';
  var idx=pasos.indexOf(e); var h='<div class="fx-progress-track">';
  for(var i=0;i<pasos.length;i++){h+='<div class="fx-progress-step '+(i<idx?'done':(i===idx?'current':''))+'">'+labels[i]+'</div>';} return h+'</div>';
}

// Verificar pedido activo para seguimiento.
function verificarPedidoActivo(pedidos) {
    var pedidoActivo = null;
    var prioridades = ['EN_CURSO', 'EN_DESTINO', 'CONFIRMADO', 'ACEPTADO'];
    for (var p = 0; p < prioridades.length && !pedidoActivo; p++) {
        for (var i = 0; i < pedidos.length; i++) {
            if (normalizarEstado(pedidos[i].estado) === prioridades[p]) { pedidoActivo = pedidos[i]; break; }
        }
    }
    if (!pedidoActivo) {
        idPedidoSeguimiento = null;
        window.estadoSeguimientoCliente = null;
        return;
    }
    idPedidoSeguimiento = pedidoActivo.id;
    window.estadoSeguimientoCliente = pedidoActivo.estado;
    cargarCoordenadasPedidoCliente(idPedidoSeguimiento);
    actualizarEstadoVisualCliente(pedidoActivo.estado);
    obtenerUbicacionChoferCliente(idPedidoSeguimiento);
}

// Actualizar estado visual del cliente.
function actualizarEstadoVisualCliente(estado) {
    switch(estado) {
        case 'PENDIENTE':
        case 'SOLICITADO':
            $("#estadoChoferCliente").html('<span class="badge badge-secondary">Esperando chofer...</span>');
            $("#btnConfirmarEntregaCliente").hide();
            break;
            
        case 'ACEPTADO':
            $("#estadoChoferCliente").html('<span class="badge badge-warning"><i class="fas fa-truck"></i> Chofer asignado - En camino al origen</span>');
            $("#btnConfirmarEntregaCliente").hide();
            break;
            
        case 'CONFIRMADO':
            $("#estadoChoferCliente").html('<span class="badge badge-info"><i class="fas fa-check-circle"></i> Chofer en el origen</span>');
            $("#btnConfirmarEntregaCliente").hide();
            break;
            
        case 'EN_CURSO':
            $("#estadoChoferCliente").html('<span class="badge badge-primary"><i class="fas fa-truck"></i> En camino al destino</span>');
            $("#btnConfirmarEntregaCliente").hide();
            break;
            
        case 'EN_DESTINO':
            $("#estadoChoferCliente").html('<span class="badge badge-success"><i class="fas fa-check-circle"></i> Chofer llegó al destino</span>');
            $("#btnConfirmarEntregaCliente").hide();
            break;
            
        case 'PAGADO':
            $("#estadoChoferCliente").html('<span class="badge badge-success"><i class="fas fa-check-circle"></i> Entregado</span>');
            $("#btnConfirmarEntregaCliente").hide();
            break;
            
        case 'CANCELADO':
            $("#estadoChoferCliente").html('<span class="badge badge-danger"><i class="fas fa-times-circle"></i> Cancelado</span>');
            $("#btnConfirmarEntregaCliente").hide();
            break;
            
        default:
            $("#estadoChoferCliente").html('<span class="badge badge-secondary">Estado desconocido</span>');
            $("#btnConfirmarEntregaCliente").hide();
    }
}

// Cargar coordenadas del pedido.
function cargarCoordenadasPedidoCliente(idPedido) {
    for (var i = 0; i < pedidosData.length; i++) {
        if (pedidosData[i].id === idPedido) {
            if (pedidosData[i].origen_gps) {
                var partesOrigen = pedidosData[i].origen_gps.split(',');
                if (partesOrigen.length === 2) origenCoordsCliente = [parseFloat(partesOrigen[0].trim()), parseFloat(partesOrigen[1].trim())];
            }
            if (pedidosData[i].destino_gps) {
                var partesDestino = pedidosData[i].destino_gps.split(',');
                if (partesDestino.length === 2) destinoCoordsCliente = [parseFloat(partesDestino[0].trim()), parseFloat(partesDestino[1].trim())];
            }
            break;
        }
    }
}

// Mostrar pedidos.
function mostrarPedidos(pedidos) {
    if (pedidos.length === 0) { $('#listaPedidos').html('<div class="fx-empty"><i class="fas fa-inbox"></i><h5>No encontramos pedidos</h5><div>Prueba cambiando los filtros o crea un nuevo pedido.</div></div>'); return; }
    var html='';
    pedidos.forEach(function(p){
      var e=normalizarEstado(p.estado), estadoClass=e.toLowerCase();
      html+='<div class="pedido-card-cliente" onclick="seleccionarPedidoCliente('+p.id+')">';
      html+='<div class="pedido-header"><div class="pedido-id">Pedido #<span>'+p.id+'</span><div class="text-muted small font-weight-normal mt-1"><i class="far fa-calendar-alt mr-1"></i>'+escapeHtml(p.fecha_envio||'Sin fecha')+'</div></div><span class="pedido-estado '+estadoClass+'">'+e.replace(/_/g,' ')+'</span></div>';
      html+=progresoPedido(e);
      html+='<div class="pedido-info"><div><i class="fas fa-map-marker-alt text-success"></i><strong>Origen</strong><br>'+escapeHtml(p.origen||'N/A')+'</div><div><i class="fas fa-flag-checkered text-danger"></i><strong>Destino</strong><br>'+escapeHtml(p.destino||'N/A')+'</div><div><i class="fas fa-user-tie"></i><strong>Chofer</strong><br>'+escapeHtml(p.chofer||'Sin asignar')+'</div><div><i class="fas fa-wallet"></i><strong>Precio</strong><br><span class="pedido-precio">Gs. '+formatNumber(p.precio||0)+'</span></div></div>';
      if(p.chofer && p.chofer!=='Sin asignar'){html+='<div class="mt-2 small text-muted">'; if(parseInt(p.chofer_calificaciones||0)>0) html+='<i class="fas fa-star text-warning mr-1"></i>'+Number(p.chofer_puntuacion||0).toFixed(2)+' ('+p.chofer_calificaciones+' calificaciones)'; else html+='<i class="far fa-star mr-1"></i>Chofer sin calificaciones'; if(p.vehiculo) html+=' &nbsp;·&nbsp; <i class="fas fa-truck mr-1"></i>'+escapeHtml(p.vehiculo)+(p.chapa?' · '+escapeHtml(p.chapa):''); html+='</div>'; }
      html+='<div class="pedido-actions">';
      html+='<a class="btn btn-sm btn-outline-dark" href="detalle_carga_envio.jsp?idpedido='+p.id+'" onclick="event.stopPropagation();"><i class="fas fa-boxes mr-1"></i>Carga y entrega'+(parseInt(p.adicionales_pendientes||0)>0?' <span class="badge badge-warning">'+parseInt(p.adicionales_pendientes)+' por revisar</span>':'')+'</a>';
      if(!esPedidoHistorial(e)) html+='<button class="btn btn-sm btn-dark" onclick="event.stopPropagation();seleccionarPedidoCliente('+p.id+')"><i class="fas fa-map-marker-alt mr-1"></i>Seguimiento</button>';
      if(e==='PENDIENTE'||e==='SOLICITADO') html+='<button class="btn btn-sm btn-outline-danger" onclick="event.stopPropagation();abrirModalCancelarCliente('+p.id+')"><i class="fas fa-times mr-1"></i>Cancelar</button>';
      if(e==='EN_DESTINO') html+='<a class="btn btn-sm btn-warning" href="pago_transferencia.jsp?idpedido='+p.id+'" onclick="event.stopPropagation();"><i class="fas fa-university mr-1"></i>Pagar por transferencia</a>';
      if(e==='PAGADO'){
        if(p.cliente_califico===true) html+='<button class="btn btn-sm btn-outline-success" disabled><i class="fas fa-check mr-1"></i>Chofer calificado</button>';
        else html+='<button class="btn btn-sm btn-warning" onclick="event.stopPropagation();mostrarModalCalificacionCliente('+p.id+')"><i class="fas fa-star mr-1"></i>Calificar chofer</button>';
        if(parseInt(p.factura_emitida_id||0)>0) html+='<button class="btn btn-sm btn-outline-secondary" onclick="event.stopPropagation();window.open(\'controlador/comprobante_servicio.jsp?idpedido='+p.id+'\',\'_blank\')"><i class="fas fa-file-invoice mr-1"></i>Factura vigente</button>';
        if(p.tiene_factura_historial===true) html+='<a class="btn btn-sm btn-outline-warning" href="solicitudes_factura.jsp?idpedido='+p.id+'" onclick="event.stopPropagation();"><i class="fas fa-file-signature mr-1"></i>Corregir / anular</a>';
      }
      if(e==='CANCELADO' && p.tiene_factura_historial===true) html+='<a class="btn btn-sm btn-outline-warning" href="solicitudes_factura.jsp?idpedido='+p.id+'" onclick="event.stopPropagation();"><i class="fas fa-file-signature mr-1"></i>Gestión de factura</a>';
      html+='</div></div>';
    });
    $('#listaPedidos').html(html);
}

// Seleccionar pedido para seguimiento.
function seleccionarPedidoCliente(idPedido) {
    var seleccionado = null;
    for (var i = 0; i < pedidosData.length; i++) { if (pedidosData[i].id === idPedido) { seleccionado = pedidosData[i]; break; } }
    if (!seleccionado || esPedidoHistorial(seleccionado.estado)) return;
    idPedidoSeguimiento = idPedido;
    cargarCoordenadasPedidoCliente(idPedido);
    window.estadoSeguimientoCliente = seleccionado.estado;
    actualizarEstadoVisualCliente(seleccionado.estado);
    obtenerUbicacionChoferCliente(idPedido);
    mostrarMensaje("Seguimiento iniciado para el pedido #" + idPedido, "info");
}

// Iniciar mapa.
function iniciarMapaCliente() {
    if (mapaCliente) { 
        mapaCliente.remove(); 
        mapaCliente = null; 
    }
    
    mapaCliente = L.map('mapaCliente').setView([-25.2637, -57.5759], 13);
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
        maxZoom: 19,
        attribution: '&copy; OpenStreetMap'
    }).addTo(mapaCliente);
}

// Obtener ubicación del chofer.
function obtenerUbicacionChoferCliente(idPedido) {
    if (!idPedido) return;
    
    $.ajax({
        type: "GET",
        url: "controlador/ubicacion_chofer.jsp",
        data: {tipo: 'obtener_ubicacion', idpedido: idPedido},
        dataType: "json",
        success: function(data) {
            console.log("Ubicación chofer:", data);
            
            if (data.estado === "ok" && data.lat != null && data.lng != null) {
                if (mapaCliente) {
                    actualizarRutaCliente(data.lat, data.lng);
                }
                
                if (data.es_reciente) {
                    $("#estadoChoferCliente").html('<span class="badge badge-success"><i class="fas fa-wifi"></i> Conectado</span>');
                } else {
                    $("#estadoChoferCliente").html('<span class="badge badge-warning"><i class="fas fa-wifi"></i> Conectando...</span>');
                }
            } else {
                $("#estadoChoferCliente").html('<span class="badge badge-secondary"><i class="fas fa-minus-circle"></i> Sin ubicación</span>');
            }
        },
        error: function(xhr, status, error) {
            console.error("Error al obtener ubicación:", error);
        }
    });
}

// Actualizar ruta en el mapa.
function actualizarRutaCliente(latChofer, lngChofer) {
    var solicitudActual = ++numeroSolicitudRutaCliente;
    var pedidoRutaId = idPedidoSeguimiento;
    var estadoRutaCliente = window.estadoSeguimientoCliente;
    if (latChofer == null || lngChofer == null) {
        console.log("Faltan coordenadas para dibujar ruta");
        return;
    }
    
    var pedidoSeguimiento = null;
    for (var i = 0; i < pedidosData.length; i++) {
        if (pedidosData[i].id === idPedidoSeguimiento) { pedidoSeguimiento = pedidosData[i]; break; }
    }
    var objetivo = null;
    if (pedidoSeguimiento) {
        if (normalizarEstado(pedidoSeguimiento.estado) === 'ACEPTADO' || normalizarEstado(pedidoSeguimiento.estado) === 'CONFIRMADO') {
            objetivo = origenCoordsCliente;
        } else if (normalizarEstado(pedidoSeguimiento.estado) === 'EN_CURSO' || normalizarEstado(pedidoSeguimiento.estado) === 'EN_DESTINO') {
            objetivo = destinoCoordsCliente;
        }
    }
    if (!objetivo) return;

    obtenerRutaDesdeUbicacionCliente(
        latChofer, lngChofer, objetivo[0], objetivo[1],
        function(resultado) {
            if (solicitudActual !== numeroSolicitudRutaCliente || pedidoRutaId !== idPedidoSeguimiento || estadoRutaCliente !== window.estadoSeguimientoCliente) return;
            if (resultado.success) {
                // Limpiar capas anteriores
                if (rutaCliente) { 
                    mapaCliente.removeLayer(rutaCliente); 
                }
                if (marcadorChoferCliente) { 
                    mapaCliente.removeLayer(marcadorChoferCliente); 
                }
                if (marcadorDestinoCliente) { 
                    mapaCliente.removeLayer(marcadorDestinoCliente); 
                }
                
                // Dibujar ruta
                rutaCliente = L.polyline(resultado.latlngs, {
                    color: '#28a745',
                    weight: 4,
                    opacity: 0.8,
                    dashArray: '10, 10'
                }).addTo(mapaCliente);
                
                // Marcador del chofer
                var iconoChofer = L.divIcon({
                    html: '<i class="fas fa-truck" style="color: #D49A2A; font-size: 30px; text-shadow: 0 0 10px rgba(212,154,42,0.5);"></i>',
                    iconSize: [30, 30],
                    className: 'vehiculo-marker'
                });
                
                marcadorChoferCliente = L.marker([latChofer, lngChofer], {icon: iconoChofer})
                    .addTo(mapaCliente)
                    .bindPopup('? Chofer en camino');
                
                // Marcador destino
                var iconoDestino = L.divIcon({
                    html: '<i class="fas fa-flag-checkered" style="color: #dc3545; font-size: 28px;"></i>',
                    iconSize: [28, 28],
                    popupAnchor: [0, -14]
                });
                
                marcadorDestinoCliente = L.marker(objetivo, {icon: iconoDestino})
                    .addTo(mapaCliente)
                    .bindPopup('? Destino');
                
                // Ajustar vista
                mapaCliente.fitBounds(rutaCliente.getBounds(), {padding: [50, 50]});
                
                // Mostrar distancia y tiempo
                $("#distanciaCliente").text(resultado.distancia + ' km');
                var horas = Math.floor(resultado.duracion / 60);
                var minutos = resultado.duracion % 60;
                $("#tiempoCliente").text(horas > 0 ? horas + 'h ' + minutos + 'min' : minutos + 'min');
                
                if (parseFloat(resultado.distancia) <= 0.5) {
                    $("#estadoChoferCliente").append(' <span class="badge badge-success">Dentro de 0,5 km</span>');
                }
            } else {
                console.log("No se pudo obtener ruta:", resultado.mensaje);
            }
        }
    );
}

// Obtener ruta.
function obtenerRutaDesdeUbicacionCliente(latOrigen, lngOrigen, latDestino, lngDestino, callback) {
    var url = 'https://router.project-osrm.org/route/v1/driving/' + 
              lngOrigen + ',' + latOrigen + ';' + 
              lngDestino + ',' + latDestino + 
              '?overview=full&geometries=geojson';
    
    $.ajax({
        url: url,
        type: 'GET',
        dataType: 'json',
        timeout: 10000,
        success: function(data) {
            if (data.routes && data.routes.length > 0) {
                var route = data.routes[0];
                var coordinates = route.geometry.coordinates;
                var latlngs = coordinates.map(function(coord) {
                    return [coord[1], coord[0]];
                });
                var distanciaKm = (route.distance / 1000).toFixed(2);
                var duracionMin = Math.round(route.duration / 60);
                callback({ 
                    success: true, 
                    latlngs: latlngs, 
                    distancia: distanciaKm, 
                    duracion: duracionMin 
                });
            } else {
                callback({ 
                    success: false, 
                    mensaje: 'No se encontró ruta' 
                });
            }
        },
        error: function() {
            callback({ 
                success: false, 
                mensaje: 'Error al obtener ruta' 
            });
        }
    });
}

// Abrir modal cancelar.
function abrirModalCancelarCliente(idPedido) {
    $("#cancelarIdPedidoCliente").text(idPedido);
    $("#motivoCancelacionCliente").val('');
    $("#mensajeCancelarCliente").html('');
    $('#modalCancelarPedidoCliente').modal('show');
}

// Confirmar cancelar.
function confirmarCancelarCliente() {
    var idPedido = $("#cancelarIdPedidoCliente").text();
    var motivo = $("#motivoCancelacionCliente").val().trim();
    
    if (!motivo) {
        $("#mensajeCancelarCliente").html('<div class="alert alert-danger">Ingrese el motivo</div>');
        return;
    }
    
    fletexConfirm("¿Cancelar este pedido?", function() {
    $.ajax({
        type: "POST",
        url: "controlador/mis_pedidos_cliente.jsp",
        data: {
            tipo: 'cancelar_pedido',
            idpedido: idPedido,
            idcliente: idCliente,
            motivo: motivo
        },
        dataType: "json",
        success: function(response) {
            if (response.estado === "ok") {
                $("#mensajeCancelarCliente").html('<div class="alert alert-success">' + response.mensaje + '</div>');
                setTimeout(function() {
                    $('#modalCancelarPedidoCliente').modal('hide');
                    cargarPedidos();
                }, 1500);
            } else {
                $("#mensajeCancelarCliente").html('<div class="alert alert-danger">' + response.mensaje + '</div>');
            }
        },
        error: function() {
            $("#mensajeCancelarCliente").html('<div class="alert alert-danger">Error al cancelar</div>');
        }
    });
    });
}

// Mostrar modal calificación.
function mostrarModalCalificacionCliente(idPedido) {
    idPedidoCalificacionCliente = idPedido;
    calificacionSeleccionadaCliente = 0;
    $('.rating-stars i').removeClass('active');
    $("#textoCalificacionCliente").text('Selecciona una puntuación');
    $("#comentarioCalificacionCliente").val('');
    $("#mensajeCalificacionCliente").html('');
    $('#modalCalificacionCliente').modal('show');
}

// Seleccionar estrella.
function seleccionarEstrellaCliente(valor) {
    calificacionSeleccionadaCliente = valor;
    $('.rating-stars i').removeClass('active');
    $('.rating-stars i').each(function() {
        if ($(this).data('value') <= valor) {
            $(this).addClass('active');
        }
    });
    var textos = ['', 'Muy malo', 'Malo', 'Regular', 'Bueno', 'Excelente'];
    $("#textoCalificacionCliente").text(textos[valor]);
}

// Enviar calificación.
function enviarCalificacionCliente() {
    if (calificacionSeleccionadaCliente === 0) {
        $("#mensajeCalificacionCliente").html('<div class="alert alert-danger">Selecciona una puntuación</div>');
        return;
    }
    
    var comentario = $("#comentarioCalificacionCliente").val().trim();
    
    $.ajax({
        type: "POST",
        url: "controlador/calificaciones.jsp",
        data: {
            tipo: 'guardar_calificacion',
            idpedido: idPedidoCalificacionCliente,
            puntuacion: calificacionSeleccionadaCliente,
            comentario: comentario,
            tipo_calificador: 'cliente'
        },
        dataType: "json",
        success: function(response) {
            if (response.estado === "ok") {
                $("#mensajeCalificacionCliente").html('<div class="alert alert-success">¡Calificación enviada!</div>');
                setTimeout(function() {
                    $('#modalCalificacionCliente').modal('hide');
                    cargarPedidos();
                }, 1200);
            } else {
                $("#mensajeCalificacionCliente").html('<div class="alert alert-danger">' + response.mensaje + '</div>');
            }
        },
        error: function() {
            $("#mensajeCalificacionCliente").html('<div class="alert alert-danger">Error al enviar calificación</div>');
        }
    });
}

// Funciones auxiliares.
function formatNumber(num) {
    if (!num) return '0';
    return num.toString().replace(/\B(?=(\d{3})+(?!\d))/g, ".");
}

function mostrarMensaje(mensaje, tipo) {
    var icono = tipo === 'success' ? 'check-circle' : (tipo === 'danger' ? 'exclamation-triangle' : 'info-circle');
    var bgColor = tipo === 'success' ? 'alert-success' : (tipo === 'danger' ? 'alert-danger' : 'alert-warning');
    var html = '<div class="alert ' + bgColor + ' alert-dismissible fade show" role="alert">' +
               '<i class="fas fa-' + icono + '"></i> ' + mensaje +
               '<button type="button" class="close" data-dismiss="alert"><span>&times;</span></button></div>';
    $("#listaPedidos").prepend(html);
    setTimeout(function() { 
        $('.alert').remove(); 
    }, 4000);
}

// Limpiar al cerrar la página.
$(window).on('beforeunload', function() {
    if (intervaloActualizacion) {
        clearInterval(intervaloActualizacion);
    }
});
</script>

<%@include file="footer.jsp"%>