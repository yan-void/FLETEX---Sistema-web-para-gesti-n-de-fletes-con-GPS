<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.Statement"%>
<%@page import="java.sql.ResultSet"%>
<%@ include file="header.jsp"%>
<%@ include file="controlador/conexion.jsp"%>
<%
    // Verificar si es chofer.
    HttpSession sesionActual = request.getSession(false);
    boolean esChofer = false;
    int idChofer = 0;
    String nombreChofer = "";
    
    if (sesionActual != null && sesionActual.getAttribute("id") != null) {
        try {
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
        } catch (Exception e) {
            // Si hay error, no es chofer
        }
    }
%>

<% if (!esChofer) { %>
    <div class="content-wrapper">
        <div class="content-header">
            <div class="container-fluid">
                <div class="row mb-2">
                    <div class="col-sm-6">
                        <h1 class="m-0">Acceso Restringido</h1>
                    </div>
                </div>
            </div>
        </div>
        <div class="content">
            <div class="container-fluid">
                <div class="row">
                    <div class="col-12">
                        <div class="card card-warning card-outline">
                            <div class="card-body text-center py-5">
                                <i class="fas fa-exclamation-triangle fa-4x text-warning mb-3"></i>
                                <h3>Acceso Restringido</h3>
                                <p class="text-muted">Esta sección es solo para choferes registrados.</p>
                                <p class="text-muted">Si eres chofer, contacta al administrador para activar tu cuenta.</p>
                                <a href="dashboard.jsp" class="btn btn-primary">
                                    <i class="fas fa-arrow-left"></i> Volver al Dashboard
                                </a>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>
<% } else { %>

<!-- Contenido para chofer. -->
<div class="content-wrapper">
    <div class="content-header">
        <div class="container-fluid">
            <div class="row mb-2">
                <div class="col-sm-6">
                    <h1 class="m-0">
                        <i class="fas fa-tasks" style="color: #D49A2A;"></i> Pedidos Disponibles
                    </h1>
                </div>
                <div class="col-sm-6">
                    <ol class="breadcrumb float-sm-right">
                        <li class="breadcrumb-item"><a href="dashboard.jsp">Inicio</a></li>
                        <li class="breadcrumb-item active">Pedidos Disponibles</li>
                    </ol>
                </div>
            </div>
        </div>
    </div>

    <div class="content">
        <div class="container-fluid">
            <!-- Info del chofer -->
            <div class="row">
                <div class="col-12">
                    <div class="callout callout-success">
                        <h5><i class="fas fa-user-check"></i> Chofer: <strong><%= nombreChofer %></strong></h5>
                        <p>
                            <i class="fas fa-truck"></i> ID Chofer: <%= idChofer %> &nbsp;|&nbsp;
                            <i class="fas fa-list"></i> <span id="totalPedidos">0</span> pedidos disponibles
                        </p>
                    </div>
                </div>
            </div>

            <!-- Agenda de trabajo: máximo 3 viajes reservados -->
            <div class="row mb-3">
                <div class="col-12">
                    <div class="card fx-agenda-card">
                        <div class="card-body">
                            <div class="row align-items-center">
                                <div class="col-lg-4 mb-3 mb-lg-0">
                                    <div class="fx-agenda-label">AGENDA DEL CHOFER</div>
                                    <div class="d-flex align-items-end">
                                        <div class="fx-cupos"><span id="cuposUsados">0</span><small>/ 3</small></div>
                                        <div class="ml-3 pb-1 text-muted" id="textoCupos">Puedes aceptar hasta 3 viajes.</div>
                                    </div>
                                    <div class="progress mt-2" style="height:8px"><div id="barraCupos" class="progress-bar bg-warning" style="width:0%"></div></div>
                                    <div class="small text-muted mt-2"><i class="far fa-clock mr-1"></i>Debe haber al menos <strong>2 horas</strong> entre los horarios programados.</div>
                                </div>
                                <div class="col-lg-8">
                                    <div class="fx-agenda-label">VIAJES RESERVADOS</div>
                                    <div id="agendaViajes" class="fx-agenda-list"><span class="text-muted">Cargando agenda...</span></div>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>

            <!-- Lista de pedidos -->
            <div class="row">
                <div class="col-12">
                    <div class="card card-primary card-outline">
                        <div class="card-header">
                            <h3 class="card-title">
                                <i class="fas fa-list"></i> Solicitudes de Pedido
                            </h3>
                        </div>
                        <div class="card-body">
                            <div id="listaPedidos">
                                <div class="text-center text-muted py-4">
                                    <i class="fas fa-spinner fa-pulse fa-2x"></i>
                                    <p class="mt-2">Cargando pedidos...</p>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>
</div>

<!-- Modal detalle. -->
<div class="modal fade" id="modalDetallePedido" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-centered">
        <div class="modal-content">
            <div class="modal-header bg-dark">
                <h5 class="modal-title text-white">
                    <i class="fas fa-truck" style="color: #D49A2A;"></i> Pedido #<span id="detalleIdPedido"></span>
                </h5>
                <button type="button" class="close text-white" data-dismiss="modal">
                    <span>&times;</span>
                </button>
            </div>
            <div class="modal-body">
                <div id="detalleContenido">
                    <div class="text-center text-muted py-4">
                        <i class="fas fa-spinner fa-pulse fa-2x"></i>
                        <p class="mt-2">Cargando detalles...</p>
                    </div>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-secondary" data-dismiss="modal">
                    <i class="fas fa-times"></i> Cerrar
                </button>
                <button type="button" class="btn btn-success" id="btnAceptarPedido" onclick="mostrarFormularioAceptacion()">
                    <i class="fas fa-check-circle"></i> Aceptar Pedido
                </button>
            </div>
        </div>
    </div>
</div>

<!-- Modal para aceptar pedido. -->
<div class="modal fade" id="modalAceptarPedido" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content">
            <div class="modal-header bg-dark">
                <h5 class="modal-title text-white">
                    <i class="fas fa-check-circle" style="color: #D49A2A;"></i> Aceptar Pedido #<span id="aceptarIdPedido"></span>
                </h5>
                <button type="button" class="close text-white" data-dismiss="modal">
                    <span>&times;</span>
                </button>
            </div>
            <div class="modal-body">
                <p>Seleccione el vehículo que usará para este pedido:</p>
                <div class="form-group">
                    <label>Vehículo <span class="text-danger">*</span></label>
                    <select class="form-control" id="selectVehiculo">
                        <option value="">Seleccione un vehículo</option>
                    </select>
                </div>
                <div id="mensajeAceptar"></div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-secondary" data-dismiss="modal">
                    <i class="fas fa-times"></i> Cancelar
                </button>
                <button type="button" class="btn btn-success" onclick="confirmarAceptarPedido()">
                    <i class="fas fa-check"></i> Confirmar
                </button>
            </div>
        </div>
    </div>
</div>

<!-- Estilos adicionales. -->
<style>
    .pedido-card {
        background: #fff;
        border-radius: 8px;
        padding: 16px 20px;
        box-shadow: 0 2px 8px rgba(0,0,0,0.06);
        border-left: 4px solid #D49A2A;
        cursor: pointer;
        margin-bottom: 12px;
        transition: all 0.3s ease;
        border: 1px solid rgba(0,0,0,0.05);
    }
    .pedido-card:hover {
        transform: translateX(4px);
        box-shadow: 0 4px 16px rgba(0,0,0,0.1);
    }
    .pedido-card .pedido-header {
        display: flex;
        justify-content: space-between;
        align-items: center;
        flex-wrap: wrap;
        gap: 8px;
    }
    .pedido-card .pedido-id {
        font-weight: 700;
        font-size: 1rem;
        color: #1A1A1A;
    }
    .pedido-card .pedido-id span {
        color: #D49A2A;
    }
    .pedido-card .pedido-estado {
        padding: 4px 12px;
        border-radius: 20px;
        font-size: 0.7rem;
        font-weight: 600;
        text-transform: uppercase;
        letter-spacing: 0.5px;
        background: #17a2b8;
        color: #fff;
    }
    .pedido-card .pedido-info {
        display: grid;
        grid-template-columns: repeat(auto-fit, minmax(150px, 1fr));
        gap: 8px;
        margin-top: 8px;
        font-size: 0.85rem;
        color: #888;
    }
    .pedido-card .pedido-info i {
        color: #D49A2A;
        width: 18px;
        margin-right: 4px;
    }
    .pedido-card .pedido-precio {
        font-weight: 700;
        color: #D49A2A;
        font-size: 1.1rem;
    }
    
    .solicitud-rating {
        color: #D49A2A;
        font-weight: 700;
    }
    #mapaSolicitud {
        width: 100%;
        height: 330px;
        border-radius: 8px;
        border: 1px solid rgba(0,0,0,0.12);
        margin-top: 10px;
    }
    .ruta-resumen {
        margin-top: 10px;
        font-size: 0.9rem;
    }

    .info-item {
        padding: 8px 0;
        border-bottom: 1px solid rgba(0,0,0,0.05);
    }
    .info-item .label {
        font-size: 0.7rem;
        text-transform: uppercase;
        color: #888;
        font-weight: 600;
        letter-spacing: 0.5px;
    }
    .info-item .value {
        font-weight: 500;
        color: #1A1A1A;
    }
    
    @media (max-width: 768px) {
        .pedido-card .pedido-info {
            grid-template-columns: 1fr;
        }
    }

    .fx-agenda-card{border:0;border-left:4px solid #D49A2A;box-shadow:0 6px 18px rgba(0,0,0,.07);border-radius:10px;background:#fff}
    .fx-agenda-label{font-size:.72rem;font-weight:800;letter-spacing:.08em;color:#6c757d;margin-bottom:5px}
    .fx-cupos{font-size:2rem;font-weight:800;color:#1A1A1A;line-height:1}.fx-cupos small{font-size:1rem;color:#8a8a8a}
    .fx-agenda-list{display:flex;gap:8px;flex-wrap:wrap}
    .fx-agenda-item{min-width:180px;padding:9px 12px;border:1px solid #e8e8e8;border-radius:9px;background:#fafafa;font-size:.82rem}
    .fx-agenda-item.actual{border-color:#D49A2A;background:#fff8e8}.fx-agenda-item strong{display:block;color:#222}.fx-agenda-item small{color:#777}
    .pedido-card.incompatible{opacity:.72;border-left:4px solid #dc3545}.pedido-card.incompatible:hover{transform:none}
    .fx-horario-badge{display:inline-block;margin-top:5px;padding:3px 7px;border-radius:12px;font-size:.72rem;font-weight:700}.fx-horario-ok{background:#e8f5e9;color:#2e7d32}.fx-horario-no{background:#fdecea;color:#b42318}
</style>

<!-- Scripts. -->
<script>
var pedidosData = [];
var pedidoSeleccionado = null;
var idChofer = <%= idChofer %>;
var nombreChofer = "<%= nombreChofer %>";
var mapaSolicitud = null;
var capaRutaSolicitud = null;
var agendaChofer = {maximo:3, cupos_usados:0, cupos_disponibles:3, viajes:[]};

$(document).ready(function() {
    cargarVehiculosChofer();
    cargarAgendaChofer(function(){ cargarPedidos(); });
});

function cargarAgendaChofer(callback) {
    $.ajax({
        type: "GET",
        url: "controlador/pedidos_chofer.jsp",
        data: {tipo:'agenda'},
        dataType: 'json',
        success: function(data){
            if (data && data.estado === 'ok') agendaChofer = data;
            renderAgendaChofer();
            if (typeof callback === 'function') callback();
        },
        error: function(){
            renderAgendaChofer();
            if (typeof callback === 'function') callback();
        }
    });
}

function renderAgendaChofer(){
    var usados = parseInt(agendaChofer.cupos_usados || 0);
    $('#cuposUsados').text(usados);
    $('#barraCupos').css('width', Math.min(100,(usados/3)*100)+'%');
    $('#textoCupos').text(usados >= 3 ? 'Agenda completa. Finaliza o cancela un viaje para liberar un cupo.' : 'Puedes aceptar ' + (3-usados) + ' viaje' + ((3-usados)===1?'':'s') + ' más.');
    var viajes = agendaChofer.viajes || [], html='';
    if(!viajes.length){ html='<span class="text-muted"><i class="fas fa-calendar-check mr-1"></i>No tienes viajes reservados.</span>'; }
    for(var i=0;i<viajes.length;i++){
        var v=viajes[i], actual=(i===0);
        html+='<div class="fx-agenda-item '+(actual?'actual':'')+'"><strong>'+(actual?'<i class="fas fa-play-circle mr-1"></i>Viaje actual':'<i class="far fa-clock mr-1"></i>Próximo #'+(i+1))+'</strong><span>Pedido #'+v.id+'</span><br><small>'+escaparHtml(v.fecha_envio||'Sin fecha')+' · '+escaparHtml((v.estado||'').replace(/_/g,' '))+'</small></div>';
    }
    $('#agendaViajes').html(html);
}

function fechaPedidoMillis(p){
    if(!p || !p.fecha_envio_iso) return null;
    var d = new Date(p.fecha_envio_iso);
    return isNaN(d.getTime()) ? null : d.getTime();
}

function compatibilidadPedido(p){
    if(parseInt(agendaChofer.cupos_usados||0) >= 3) return {ok:false, mensaje:'Agenda completa: ya tienes 3 viajes programados.'};
    var nueva=fechaPedidoMillis(p), viajes=agendaChofer.viajes||[];
    if(nueva===null) return {ok:false,mensaje:'La solicitud no tiene una fecha programada válida.'};
    for(var i=0;i<viajes.length;i++){
        var d=new Date(viajes[i].fecha_envio_iso).getTime();
        if(!isNaN(d) && Math.abs(nueva-d) < 2*60*60*1000){
            return {ok:false,mensaje:'Horario incompatible con el pedido #'+viajes[i].id+'. Debe existir una diferencia mínima de 2 horas.'};
        }
    }
    return {ok:true,mensaje:'Horario compatible con tu agenda.'};
}

function cargarVehiculosChofer() {
    $.ajax({
        type: "GET",
        url: "controlador/pedidos_chofer.jsp",
        data: {tipo: 'listar_vehiculos', idchofer: idChofer, idpedido: (pedidoSeleccionado ? pedidoSeleccionado.id : '')},
        dataType: "json",
        success: function(data) {
            var options = '<option value="">Seleccione un vehículo</option>';
            for (var i = 0; i < data.length; i++) {
                options += '<option value="' + data[i].id + '">' + data[i].descripcion + '</option>';
            }
            $("#selectVehiculo").html(options);
        }
    });
}

function cargarPedidos() {
    $.ajax({
        type: "GET",
        url: "controlador/pedidos_chofer.jsp",
        data: {tipo: 'listar'},
        dataType: "json",
        success: function(data) {
            pedidosData = data;
            mostrarPedidos(data);
            $("#totalPedidos").text(data.length);
        },
        error: function(xhr, status, error) {
            console.error("Error al cargar pedidos:", status, error, xhr.responseText);
            $("#listaPedidos").html('<div class="alert alert-danger text-center">Error al cargar los pedidos</div>');
        }
    });
}

function mostrarPedidos(pedidos) {
    var html = '';
    
    if (pedidos.length === 0) {
        html = '<div class="text-center text-muted py-4"><i class="fas fa-inbox fa-3x"></i><p class="mt-2">No hay pedidos disponibles</p></div>';
        $("#listaPedidos").html(html);
        return;
    }
    
    for (var i = 0; i < pedidos.length; i++) {
        var p = pedidos[i];
        var comp = compatibilidadPedido(p);
        html += '<div class="pedido-card '+(comp.ok?'':'incompatible')+'" onclick="verDetalle(' + p.id + ')">';
        html += '  <div class="pedido-header">';
        html += '    <div class="pedido-id">Pedido #<span>' + p.id + '</span></div>';
        html += '    <div><span class="pedido-estado">' + (p.estado || 'Solicitado') + '</span></div>';
        html += '  </div>';
        html += '  <div class="pedido-info">';
        html += '    <div><i class="fas fa-user"></i> ' + (p.cliente || 'N/A') + ' <span class="solicitud-rating">' + textoCalificacion(p.cliente_puntuacion, p.cliente_calificaciones) + '</span></div>';
        html += '    <div><i class="fas fa-map-marker-alt text-success"></i> ' + (p.origen || 'N/A') + '</div>';
        html += '    <div><i class="fas fa-map-marker-alt text-danger"></i> ' + (p.destino || 'N/A') + '</div>';
        html += '    <div><i class="fas fa-calendar"></i> ' + (p.fecha_envio || 'N/A') + '</div>';
        html += '    <div class="pedido-precio">Gs ' + (p.precio ? formatNumber(p.precio) : '0') + '</div>';
        html += '    <div><span class="fx-horario-badge '+(comp.ok?'fx-horario-ok':'fx-horario-no')+'"><i class="fas '+(comp.ok?'fa-check-circle':'fa-clock')+' mr-1"></i>'+escaparHtml(comp.mensaje)+'</span></div>';
        html += '  </div>';
        html += '</div>';
    }
    
    $("#listaPedidos").html(html);
}

function verDetalle(idPedido) {
    var pedido = null;
    for (var i = 0; i < pedidosData.length; i++) {
        if (pedidosData[i].id === idPedido) {
            pedido = pedidosData[i];
            break;
        }
    }
    
    if (!pedido) {
        mostrarMensaje("No se encontró el pedido", "danger");
        return;
    }
    
    pedidoSeleccionado = pedido;
    $("#detalleIdPedido").text(pedido.id);
    var comp = compatibilidadPedido(pedido);
    $("#btnAceptarPedido").prop("disabled", !comp.ok).toggleClass("btn-success", comp.ok).toggleClass("btn-secondary", !comp.ok)
        .attr("title", comp.mensaje);
    cargarDetallePedido(idPedido);
    $("#modalDetallePedido").modal('show');
}

function cargarDetallePedido(idPedido) {
    $.ajax({
        type: "GET",
        url: "controlador/pedidos_chofer.jsp",
        data: {tipo: 'detalle', idpedido: idPedido},
        dataType: "json",
        success: function(data) {
            mostrarDetalle(data);
        },
        error: function() {
            $("#detalleContenido").html('<div class="alert alert-danger">Error al cargar los detalles</div>');
        }
    });
}

function mostrarDetalle(data) {
    if (!data || data.estado === 'error') {
        $("#detalleContenido").html('<div class="alert alert-danger">Error al cargar los detalles</div>');
        return;
    }
    
    var html = '<div class="row">';
    html += '  <div class="col-md-6">';
    html += '    <div class="info-item"><div class="label">Cliente</div><div class="value">' + (data.cliente || 'N/A') + ' <span class="solicitud-rating">' + textoCalificacion(data.cliente_puntuacion, data.cliente_calificaciones) + '</span></div></div>';
    html += '    <div class="info-item"><div class="label">Tipo de Vehículo</div><div class="value">' + (data.tipo_vehiculo || 'N/A') + '</div></div>';
    html += '    <div class="info-item"><div class="label">Método de Pago</div><div class="value">' + (data.metodo_pago || 'N/A') + '</div></div>';
    html += '  </div>';
    html += '  <div class="col-md-6">';
    html += '    <div class="info-item"><div class="label">Fecha de Envío</div><div class="value">' + (data.fecha_envio || 'N/A') + '</div></div>';
    html += '    <div class="info-item"><div class="label">Precio Estimado</div><div class="value" style="color: #D49A2A; font-weight: 700;">Gs ' + (data.precio ? formatNumber(data.precio) : '0') + '</div></div>';
    html += '    <div class="info-item"><div class="label">Estado</div><div class="value"><span class="pedido-estado">' + (data.estado || 'Solicitado') + '</span></div></div>';
    html += '  </div>';
    html += '</div>';
    
    html += '<hr>';
    html += '<div class="row">';
    html += '  <div class="col-md-6">';
    html += '    <h6><i class="fas fa-map-marker-alt text-success"></i> Origen</h6>';
    html += '    <p><strong>' + (data.origen_ciudad || 'N/A') + '</strong> - ' + (data.origen_barrio || 'N/A') + '</p>';
    html += '  </div>';
    html += '  <div class="col-md-6">';
    html += '    <h6><i class="fas fa-map-marker-alt text-danger"></i> Destino</h6>';
    html += '    <p><strong>' + (data.destino_ciudad || 'N/A') + '</strong> - ' + (data.destino_barrio || 'N/A') + '</p>';
    html += '  </div>';
    html += '</div>';

    html += '<hr>';
    html += '<h6><i class="fas fa-route" style="color: #D49A2A;"></i> Ruta estimada del pedido</h6>';
    if (data.origen_gps && data.destino_gps) {
        html += '<div id="mapaSolicitud"></div>';
        html += '<div id="resumenRutaSolicitud" class="ruta-resumen text-muted"><i class="fas fa-spinner fa-spin"></i> Calculando ruta por calles...</div>';
    } else {
        html += '<div class="alert alert-warning mb-0">Este pedido no tiene coordenadas GPS completas para mostrar la ruta.</div>';
    }
    
    if (data.detalles && data.detalles.length > 0) {
        html += '<hr>';
        html += '<h6><i class="fas fa-boxes" style="color: #D49A2A;"></i> Detalles de la Carga</h6>';
        html += '<div class="table-responsive">';
        html += '  <table class="table table-bordered table-sm" style="font-size: 0.85rem;">';
        html += '    <thead style="background: #1A1A1A; color: #F8F6F0;">';
        html += '      <tr><th>Tipo de Carga</th><th>Cantidad</th><th>Descripción</th></tr>';
        html += '    </thead>';
        html += '    <tbody>';
        for (var i = 0; i < data.detalles.length; i++) {
            var d = data.detalles[i];
            html += '      <tr>';
            html += '        <td>' + (d.nombre_carga || 'N/A') + '</td>';
            html += '        <td>' + (d.cantidad || 0) + '</td>';
            html += '        <td>' + descripcionCargaHtml(d.descripcion) + '</td>';
            html += '      </tr>';
        }
        html += '    </tbody>';
        html += '  </table>';
        html += '</div>';
    }
    
    $("#detalleContenido").html(html);

    if (data.origen_gps && data.destino_gps) {
        setTimeout(function() { mostrarMapaSolicitud(data.origen_gps, data.destino_gps); }, 250);
    }
}

function mostrarFormularioAceptacion() {
    if (!pedidoSeleccionado) return;
    var comp = compatibilidadPedido(pedidoSeleccionado);
    if(!comp.ok){ mostrarMensaje(comp.mensaje, 'warning'); return; }
    $('#modalDetallePedido').modal('hide');
    cargarVehiculosChofer();
    
    $("#aceptarIdPedido").text(pedidoSeleccionado.id);
    $("#mensajeAceptar").html('');
    $('#modalAceptarPedido').modal('show');
}

function confirmarAceptarPedido() {
    var idVehiculo = $("#selectVehiculo").val();
    
    if (!idVehiculo) {
        $("#mensajeAceptar").html('<div class="alert alert-danger alert-dismissible fade show" style="margin-top: 10px;"><i class="fas fa-exclamation-triangle"></i> Seleccione un vehículo<button type="button" class="close" data-dismiss="alert"><span>&times;</span></button></div>');
        return;
    }
    
    fletexConfirm("¿Está seguro que desea aceptar este pedido con el vehículo seleccionado?", function() {
    $.ajax({
        type: "POST",
        url: "controlador/pedidos_chofer.jsp",
        data: {
            tipo: 'aceptar',
            idpedido: pedidoSeleccionado.id,
            idchofer: idChofer,
            idvehiculo: idVehiculo
        },
        dataType: "json",
        success: function(response) {
            if (response.estado === "ok") {
                $("#mensajeAceptar").html('<div class="alert alert-success" style="margin-top: 10px;"><i class="fas fa-check-circle"></i> Pedido aceptado correctamente</div>');
                setTimeout(function() {
                    $('#modalAceptarPedido').modal('hide');
                    cargarAgendaChofer(function(){ cargarPedidos(); });
                }, 1500);
            } else {
                $("#mensajeAceptar").html('<div class="alert alert-danger" style="margin-top: 10px;"><i class="fas fa-exclamation-triangle"></i> ' + (response.mensaje || "Error desconocido") + '</div>');
                cargarAgendaChofer(function(){ cargarPedidos(); });
            }
        },
        error: function() {
            $("#mensajeAceptar").html('<div class="alert alert-danger" style="margin-top: 10px;"><i class="fas fa-exclamation-triangle"></i> Error al aceptar el pedido</div>');
        }
    });
    });
}

function escaparHtml(texto) {
    return String(texto == null ? '' : texto)
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#039;');
}

function descripcionCargaHtml(texto) {
    return escaparHtml(texto || '-').replace(/\r?\n/g, '<br>');
}

function textoCalificacion(promedio, cantidad) {
    cantidad = parseInt(cantidad || 0);
    if (cantidad <= 0) return '<span class="text-muted">Sin calificaciones</span>';
    var valor = parseFloat(promedio || 0);
    return '<i class="fas fa-star"></i> ' + valor.toFixed(2) + ' <small class="text-muted">(' + cantidad + ')</small>';
}

function parsearGps(valor) {
    if (!valor) return null;
    var partes = valor.split(',');
    if (partes.length !== 2) return null;
    var lat = parseFloat(partes[0].trim());
    var lng = parseFloat(partes[1].trim());
    if (!isFinite(lat) || !isFinite(lng)) return null;
    return [lat, lng];
}

function mostrarMapaSolicitud(origenGps, destinoGps) {
    var origen = parsearGps(origenGps);
    var destino = parsearGps(destinoGps);
    if (!origen || !destino || typeof L === 'undefined') {
        $('#resumenRutaSolicitud').html('<span class="text-danger">No se pudo cargar el mapa.</span>');
        return;
    }

    if (mapaSolicitud) {
        mapaSolicitud.remove();
        mapaSolicitud = null;
    }

    mapaSolicitud = L.map('mapaSolicitud');
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
        maxZoom: 19,
        attribution: '&copy; OpenStreetMap'
    }).addTo(mapaSolicitud);

    L.marker(origen).addTo(mapaSolicitud).bindPopup('Origen');
    L.marker(destino).addTo(mapaSolicitud).bindPopup('Destino');
    mapaSolicitud.fitBounds(L.latLngBounds([origen, destino]), {padding: [30, 30]});

    var url = 'https://router.project-osrm.org/route/v1/driving/' +
              origen[1] + ',' + origen[0] + ';' + destino[1] + ',' + destino[0] +
              '?overview=full&geometries=geojson';

    fetch(url)
        .then(function(r) { if (!r.ok) throw new Error('OSRM'); return r.json(); })
        .then(function(data) {
            if (!data.routes || !data.routes.length) throw new Error('Sin ruta');
            var ruta = data.routes[0];
            capaRutaSolicitud = L.geoJSON(ruta.geometry).addTo(mapaSolicitud);
            mapaSolicitud.fitBounds(capaRutaSolicitud.getBounds(), {padding: [25, 25]});
            var km = (ruta.distance / 1000).toFixed(1);
            var minutos = Math.round(ruta.duration / 60);
            $('#resumenRutaSolicitud').html('<strong>Distancia:</strong> ' + km + ' km &nbsp;|&nbsp; <strong>Tiempo estimado:</strong> ' + minutos + ' min');
        })
        .catch(function() {
            $('#resumenRutaSolicitud').html('<span class="text-warning">No se pudo calcular la ruta por calles. Se muestran origen y destino.</span>');
        });

    setTimeout(function(){ if (mapaSolicitud) mapaSolicitud.invalidateSize(); }, 300);
}

function formatNumber(num) {
    if (!num) return '0';
    return num.toString().replace(/\B(?=(\d{3})+(?!\d))/g, ".");
}

function mostrarMensaje(mensaje, tipo) {
    var icono = tipo === 'success' ? 'check-circle' : 'exclamation-triangle';
    var bgColor = tipo === 'success' ? 'alert-success' : 'alert-danger';
    var html = '<div class="alert ' + bgColor + ' alert-dismissible fade show" style="margin-bottom: 16px;">' +
               '<i class="fas fa-' + icono + '"></i> ' + mensaje +
               '<button type="button" class="close" data-dismiss="alert"><span>&times;</span></button></div>';
    var container = $('#listaPedidos');
    container.prepend(html);
    setTimeout(function() { container.find('.alert').remove(); }, 4000);
}
</script>

<% } %>

<%@include file="footer.jsp"%>