<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
request.setCharacterEncoding("UTF-8");
response.setCharacterEncoding("UTF-8");
response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
response.setHeader("Pragma", "no-cache");
response.setDateHeader("Expires", 0);

HttpSession sesion = request.getSession(false);
if (sesion == null || !"1".equals(String.valueOf(sesion.getAttribute("logueado")))) {
    response.sendRedirect("index.jsp");
    return;
}

boolean rolEsAdmin = Boolean.TRUE.equals(sesion.getAttribute("es_admin"));
boolean rolEsChofer = !rolEsAdmin && Boolean.TRUE.equals(sesion.getAttribute("es_chofer"));
String modoActual = sesion.getAttribute("modo_actual") != null ? sesion.getAttribute("modo_actual").toString() : "CLIENTE";
if (rolEsAdmin) modoActual = "ADMIN";
int gestionesChoferPendientes=0;
if(rolEsChofer&&"CHOFER".equals(modoActual)){
    Object usuarioGestion=sesion.getAttribute("id_usuario");if(usuarioGestion==null)usuarioGestion=sesion.getAttribute("id");
    try(java.sql.Connection cg=com.mycompany.fletex1.util.ConexionDB.getConnection();java.sql.PreparedStatement pg=cg.prepareStatement(
        "SELECT (SELECT COUNT(*) FROM solicitudes_anulacion_factura WHERE id_chofer_revisor=? AND estado='REVISION_CHOFER')+(SELECT COUNT(*) FROM ajustes_liquidacion_chofer WHERE id_chofer=? AND tipo='REINTEGRO' AND estado='PENDIENTE')")){
        int ug=Integer.parseInt(String.valueOf(usuarioGestion));pg.setInt(1,ug);pg.setInt(2,ug);try(java.sql.ResultSet rg=pg.executeQuery()){if(rg.next())gestionesChoferPendientes=rg.getInt(1);}
    }catch(Exception ignored){}
}

String paginaActual = request.getServletPath();
if (paginaActual != null && paginaActual.lastIndexOf('/') >= 0) paginaActual = paginaActual.substring(paginaActual.lastIndexOf('/') + 1);

java.util.Set<String> paginasAdmin = new java.util.HashSet<String>(java.util.Arrays.asList(
    "usuarios.jsp","choferes.jsp","vehiculos.jsp","marcas.jsp","modelo.jsp","color.jsp",
    "tipos_vehiculo.jsp","ciudades.jsp","barrios.jsp","tipos_carga.jsp","metodos_pago.jsp","estados_pedido.jsp","admin_pagos.jsp","admin_liquidaciones.jsp","admin_anulaciones_factura.jsp","informes_admin.jsp","informes_especificos_admin.jsp","configuracion_fiscal.jsp"
));
java.util.Set<String> paginasChofer = new java.util.HashSet<String>(java.util.Arrays.asList(
    "agregar_vehiculo.jsp","pedidos_chofer.jsp","mis_envios_chofer.jsp","informes_chofer.jsp","gestiones_chofer.jsp","checklist_carga.jsp"
));
java.util.Set<String> paginasCliente = new java.util.HashSet<String>(java.util.Arrays.asList(
    "vistacabeceradetalle.jsp","mis_pedidos_cliente.jsp","pago_transferencia.jsp","solicitudes_factura.jsp","convertirse_chofer.jsp","informes_cliente.jsp"
));

if (rolEsAdmin) {
// el administrador permanece exclusivamente en el área administrativa.
    // Dashboard y perfil son las únicas vistas comunes habilitadas para este rol.
    java.util.Set<String> paginasComunesAdmin = new java.util.HashSet<String>(java.util.Arrays.asList(
        "dashboard.jsp","perfil.jsp","detalle_carga_envio.jsp"
    ));
    if (!paginasAdmin.contains(paginaActual) && !paginasComunesAdmin.contains(paginaActual)) {
        response.sendRedirect("dashboard.jsp?acceso=solo_admin");
        return;
    }
} else {
    if (paginasAdmin.contains(paginaActual)) {
        response.sendRedirect("dashboard.jsp?acceso=denegado");
        return;
    }
    if (paginasChofer.contains(paginaActual) && (!rolEsChofer || !"CHOFER".equals(modoActual))) {
        response.sendRedirect("dashboard.jsp?acceso=modo_chofer");
        return;
    }
    if (paginasCliente.contains(paginaActual) && "CHOFER".equals(modoActual)) {
        response.sendRedirect("dashboard.jsp?acceso=modo_cliente");
        return;
    }
    if ("convertirse_chofer.jsp".equals(paginaActual) && rolEsChofer) {
        response.sendRedirect("dashboard.jsp");
        return;
    }
}
%>
<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1, shrink-to-fit=no">
  <title>Fletex | Sistema de Gestión</title>
  <link rel="stylesheet" href="vendor/fonts/fletex-fonts.css">
  <link rel="stylesheet" href="plugins/fontawesome-free/css/all.min.css">
  <link rel="stylesheet" href="dist/css/adminlte.min.css">
  <link rel="stylesheet" href="plugins/datatables-bs4/css/dataTables.bootstrap4.min.css">
  <link rel="stylesheet" href="plugins/datatables-responsive/css/responsive.bootstrap4.min.css">
  <link rel="stylesheet" href="plugins/icheck-bootstrap/icheck-bootstrap.min.css">
  <link rel="stylesheet" href="plugins/sweetalert2/sweetalert2.min.css">
  <link rel="stylesheet" href="vendor/leaflet/leaflet.css?v=73">
  <script src="vendor/leaflet/leaflet.js?v=73"></script>
  <script src="plugins/jquery/jquery.min.js"></script>
  <script src="plugins/bootstrap/js/bootstrap.bundle.min.js"></script>
  <script src="plugins/sweetalert2/sweetalert2.all.min.js"></script>
  <link rel="stylesheet" href="css/custom-theme.css?v=73">
  <link rel="stylesheet" href="css/animation.css">
  <link rel="stylesheet" href="css/dashboard.css">
  <link rel="stylesheet" href="css/fletex-alerts.css?v=47">
  <script>
    // Centraliza los mensajes y confirmaciones de la interfaz.
    window.fletexAlert = function(message, forcedType) {
      var texto = String(message == null ? '' : message);
      var tipo = forcedType || 'info';
      if (!forcedType) {
        if (/error|no pudo|no se pudo|rechaz|inválid|invalido/i.test(texto)) tipo = 'error';
        else if (/correctamente|finalizad|enviado|iniciado|llegaste|copiado|confirmad/i.test(texto)) tipo = 'success';
        else if (/debes|primero|selecciona|no hay|no soporta|desactiva|programado/i.test(texto)) tipo = 'warning';
      }
      return Swal.fire({
        title: 'FLETEX dice',
        text: texto,
        icon: tipo,
        confirmButtonText: 'Aceptar',
        confirmButtonColor: tipo === 'success' ? '#198754' : '#D49A2A'
      });
    };

    window.alert = function(message) {
      window.fletexAlert(message);
    };

    window.fletexConfirm = function(message, onConfirm) {
      return Swal.fire({
        title: 'FLETEX dice',
        text: String(message == null ? '' : message),
        icon: 'question',
        showCancelButton: true,
        confirmButtonText: 'Sí, confirmar',
        cancelButtonText: 'Cancelar',
        confirmButtonColor: '#198754',
        cancelButtonColor: '#6c757d',
        reverseButtons: true
      }).then(function(result) {
        if (result.isConfirmed && typeof onConfirm === 'function') onConfirm();
        return result.isConfirmed;
      });
    };

    window.fletexConfirmForm = function(form, message) {
      if (form.getAttribute('data-fletex-confirmado') === '1') {
        form.removeAttribute('data-fletex-confirmado');
        return true;
      }
      window.fletexConfirm(message, function() {
        form.setAttribute('data-fletex-confirmado', '1');
        if (typeof form.requestSubmit === 'function') form.requestSubmit();
        else form.submit();
      });
      return false;
    };
  </script>
  <style>
    #mapaPedido { height:420px; width:100%; border-radius:4px; border:1px solid #ddd; z-index:1; position:relative; }
    .leaflet-container { z-index:1; }
    select.form-control { position:relative; z-index:10; pointer-events:auto !important; }
    .modo-badge { font-size:.72rem; letter-spacing:.03em; }
  </style>
</head>
<body class="hold-transition sidebar-mini">
<div class="wrapper">
  <nav class="main-header navbar navbar-expand navbar-white navbar-light">
    <ul class="navbar-nav">
      <li class="nav-item"><a class="nav-link" data-widget="pushmenu" href="#" role="button"><i class="fas fa-bars"></i></a></li>
      <li class="nav-item d-none d-sm-inline-block"><a href="dashboard.jsp" class="nav-link">Inicio</a></li>
    </ul>
    <ul class="navbar-nav ml-auto align-items-center">
      <li class="nav-item mr-2">
        <% if (rolEsAdmin) { %><span class="badge badge-danger modo-badge">ADMINISTRADOR</span>
        <% } else if ("CHOFER".equals(modoActual)) { %><span class="badge badge-warning modo-badge">MODO CHOFER</span>
        <% } else { %><span class="badge badge-info modo-badge">MODO CLIENTE</span><% } %>
      </li>
      <li class="nav-item"><a class="nav-link" data-widget="fullscreen" href="#" role="button"><i class="fas fa-expand-arrows-alt"></i></a></li>
      <li class="nav-item"><span class="nav-link d-flex align-items-center"><img src="dist/img/fletex/fletex-isotipo.png" alt="FLETEX" style="width:28px;height:28px;object-fit:contain;border-radius:7px;margin-right:8px;background:#fff;padding:2px">Hola, <strong class="ml-1"><%= sesion.getAttribute("user") %></strong></span></li>
    </ul>
  </nav>

  <aside class="main-sidebar sidebar-dark-primary elevation-4">
    <a href="dashboard.jsp" class="brand-link">
      <img src="dist/img/fletex/fletex-isotipo.png" alt="FLETEX" class="brand-image elevation-3" style="opacity:1;object-fit:contain;background:#fff;border-radius:8px;padding:2px">
      <span class="brand-text font-weight-bold">FLETEX</span>
    </a>
    <div class="sidebar">
      <div class="user-panel mt-3 pb-3 mb-3 d-flex">
        <div class="image"><img src="dist/img/fletex/fletex-isotipo.png" class="img-circle elevation-2" alt="FLETEX" style="background:#fff;object-fit:contain;padding:2px"></div>
        <div class="info"><a href="perfil.jsp" class="d-block"><%= sesion.getAttribute("user") %></a><small style="color:#9aa0a6">Ver perfil</small></div>
      </div>
      <nav class="mt-2">
        <ul class="nav nav-pills nav-sidebar flex-column" data-widget="treeview" role="menu">
          <li class="nav-item"><a href="dashboard.jsp" class="nav-link"><i class="nav-icon fas fa-home"></i><p>Inicio</p></a></li>

<% if (rolEsAdmin) { %>
          <li class="nav-header">ADMINISTRACIÓN</li>
          <li class="nav-item"><a href="admin_pagos.jsp" class="nav-link"><i class="nav-icon fas fa-money-check-alt"></i><p>Pagos de clientes</p></a></li>
          <li class="nav-item"><a href="admin_liquidaciones.jsp" class="nav-link"><i class="nav-icon fas fa-hand-holding-usd"></i><p>Liquidaciones choferes</p></a></li>
          <li class="nav-item"><a href="admin_anulaciones_factura.jsp" class="nav-link"><i class="nav-icon fas fa-file-invoice"></i><p>Anulaciones de factura</p></a></li>
          <li class="nav-item has-treeview">
            <a href="#" class="nav-link"><i class="nav-icon fas fa-chart-bar"></i><p>Informes<i class="right fas fa-angle-left"></i></p></a>
            <ul class="nav nav-treeview">
              <li class="nav-item"><a href="informes_admin.jsp" class="nav-link"><i class="far fa-circle nav-icon"></i><p>Informe general</p></a></li>
              <li class="nav-item"><a href="informes_especificos_admin.jsp" class="nav-link"><i class="far fa-circle nav-icon"></i><p>Informe específico</p></a></li>
            </ul>
          </li>
          <li class="nav-item has-treeview">
            <a href="#" class="nav-link"><i class="nav-icon fas fa-users"></i><p>Gestión de Usuarios<i class="right fas fa-angle-left"></i></p></a>
            <ul class="nav nav-treeview">
              <li class="nav-item"><a href="usuarios.jsp" class="nav-link"><i class="far fa-circle nav-icon"></i><p>Usuarios</p></a></li>
              <li class="nav-item"><a href="choferes.jsp" class="nav-link"><i class="far fa-circle nav-icon"></i><p>Choferes</p></a></li>
            </ul>
          </li>
          <li class="nav-item has-treeview">
            <a href="#" class="nav-link"><i class="nav-icon fas fa-truck-moving"></i><p>Flota Vehicular<i class="right fas fa-angle-left"></i></p></a>
            <ul class="nav nav-treeview">
              <li class="nav-item"><a href="vehiculos.jsp" class="nav-link"><i class="far fa-circle nav-icon"></i><p>Vehículos</p></a></li>
              <li class="nav-item"><a href="marcas.jsp" class="nav-link"><i class="far fa-circle nav-icon"></i><p>Marcas</p></a></li>
              <li class="nav-item"><a href="modelo.jsp" class="nav-link"><i class="far fa-circle nav-icon"></i><p>Modelos</p></a></li>
              <li class="nav-item"><a href="color.jsp" class="nav-link"><i class="far fa-circle nav-icon"></i><p>Colores</p></a></li>
              <li class="nav-item"><a href="tipos_vehiculo.jsp" class="nav-link"><i class="far fa-circle nav-icon"></i><p>Tipos de vehículo</p></a></li>
            </ul>
          </li>
          <li class="nav-item has-treeview">
            <a href="#" class="nav-link"><i class="nav-icon fas fa-map-marker-alt"></i><p>Ubicaciones<i class="right fas fa-angle-left"></i></p></a>
            <ul class="nav nav-treeview">
              <li class="nav-item"><a href="ciudades.jsp" class="nav-link"><i class="far fa-circle nav-icon"></i><p>Ciudades</p></a></li>
              <li class="nav-item"><a href="barrios.jsp" class="nav-link"><i class="far fa-circle nav-icon"></i><p>Barrios</p></a></li>
            </ul>
          </li>
          <li class="nav-item has-treeview">
            <a href="#" class="nav-link"><i class="nav-icon fas fa-cogs"></i><p>Configuración<i class="right fas fa-angle-left"></i></p></a>
            <ul class="nav nav-treeview">
              <li class="nav-item"><a href="tipos_carga.jsp" class="nav-link"><i class="far fa-circle nav-icon"></i><p>Tipos de carga</p></a></li>
              <li class="nav-item"><a href="metodos_pago.jsp" class="nav-link"><i class="far fa-circle nav-icon"></i><p>Métodos de pago</p></a></li>
              <li class="nav-item"><a href="estados_pedido.jsp" class="nav-link"><i class="far fa-circle nav-icon"></i><p>Estados del pedido</p></a></li>
              <li class="nav-item"><a href="configuracion_fiscal.jsp" class="nav-link"><i class="far fa-circle nav-icon"></i><p>Configuración fiscal</p></a></li>
            </ul>
          </li>
<% } else if ("CHOFER".equals(modoActual)) { %>
          <li class="nav-header">CHOFER</li>
          <li class="nav-item"><a href="agregar_vehiculo.jsp" class="nav-link"><i class="nav-icon fas fa-truck"></i><p>Agregar vehículo</p></a></li>
          <li class="nav-item"><a href="pedidos_chofer.jsp" class="nav-link"><i class="nav-icon fas fa-clipboard-list"></i><p>Solicitudes</p></a></li>
          <li class="nav-item"><a href="mis_envios_chofer.jsp" class="nav-link"><i class="nav-icon fas fa-route"></i><p>Envíos chofer</p></a></li>
          <li class="nav-item"><a href="gestiones_chofer.jsp" class="nav-link"><i class="nav-icon fas fa-clipboard-check"></i><p>Revisiones y devoluciones <%if(gestionesChoferPendientes>0){%><span class="badge badge-danger right"><%=gestionesChoferPendientes%></span><%}%></p></a></li>
          <li class="nav-item"><a href="informes_chofer.jsp" class="nav-link"><i class="nav-icon fas fa-chart-line"></i><p>Mis informes</p></a></li>
          <li class="nav-item"><a href="controlador/cambiar_modo.jsp?modo=cliente" class="nav-link"><i class="nav-icon fas fa-exchange-alt"></i><p>Volver como cliente</p></a></li>
<% } else { %>
          <li class="nav-header">CLIENTE</li>
          <li class="nav-item"><a href="vistacabeceradetalle.jsp" class="nav-link"><i class="nav-icon fas fa-plus-circle"></i><p>Realizar pedido</p></a></li>
          <li class="nav-item"><a href="mis_pedidos_cliente.jsp" class="nav-link"><i class="nav-icon fas fa-box"></i><p>Envíos cliente</p></a></li>
          <li class="nav-item"><a href="solicitudes_factura.jsp" class="nav-link"><i class="nav-icon fas fa-file-invoice-dollar"></i><p>Gestión de facturas</p></a></li>
          <li class="nav-item"><a href="informes_cliente.jsp" class="nav-link"><i class="nav-icon fas fa-chart-pie"></i><p>Mis informes</p></a></li>
          <% if (rolEsChofer) { %>
          <li class="nav-item"><a href="controlador/cambiar_modo.jsp?modo=chofer" class="nav-link"><i class="nav-icon fas fa-id-card-alt"></i><p>Iniciar como chofer</p></a></li>
          <% } else { %>
          <li class="nav-item"><a href="convertirse_chofer.jsp" class="nav-link"><i class="nav-icon fas fa-user-plus"></i><p>Convertirse en chofer</p></a></li>
          <% } %>
<% } %>
          <li class="nav-item mt-3"><a href="perfil.jsp" class="nav-link"><i class="nav-icon fas fa-user-circle"></i><p>Mi perfil</p></a></li>
          <li class="nav-item"><a href="logout.jsp" class="nav-link"><i class="nav-icon fas fa-sign-out-alt text-danger"></i><p>Cerrar sesión</p></a></li>
        </ul>
      </nav>
    </div>
  </aside>
