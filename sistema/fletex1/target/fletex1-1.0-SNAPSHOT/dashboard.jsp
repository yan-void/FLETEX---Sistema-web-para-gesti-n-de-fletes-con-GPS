<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@page import="java.text.DecimalFormat"%>
<%@include file="header.jsp"%>
<%
// Verifica la sesión antes de procesar contenido protegido.
if (request.getSession(false) == null || !"1".equals(String.valueOf(request.getSession(false).getAttribute("logueado")))) {
    response.sendRedirect("index.jsp");
    return;
}
%>
<%
Integer idUsuarioDashboard = null;
Object idSesionDashboard = sesion.getAttribute("id_usuario");
if (idSesionDashboard instanceof Integer) {
    idUsuarioDashboard = (Integer) idSesionDashboard;
} else if (idSesionDashboard != null) {
    try { idUsuarioDashboard = Integer.valueOf(idSesionDashboard.toString()); } catch (Exception ignore) {}
}
if (idUsuarioDashboard == null) {
    try { idUsuarioDashboard = Integer.valueOf(String.valueOf(sesion.getAttribute("id"))); } catch (Exception ignore) { idUsuarioDashboard = 0; }
}

int metrica1 = 0, metrica2 = 0, metrica3 = 0, metrica4 = 0;
double puntuacionDashboard = 0.0;
java.math.BigDecimal montoDashboard = java.math.BigDecimal.ZERO;
String ultimoTitulo = "Todavía no hay movimientos";
String ultimoSubtitulo = "Cuando tengas actividad reciente aparecerá aquí.";
String ultimoEstado = "SIN ACTIVIDAD";
String ultimoFecha = "";
String ultimoLink = "#";
String proximoViajeDashboard = "Sin viajes programados";
String proximoFechaDashboard = "";
boolean dashboardDbOk = true;
String dashboardDbError = "";
Connection dashConn = null;
PreparedStatement dashPs = null;
ResultSet dashRs = null;
try {
    Class.forName("org.postgresql.Driver");
    dashConn = com.mycompany.fletex1.util.ConexionDB.getConnection();

    // La puntuación pertenece siempre a la cuenta actual.
    dashPs = dashConn.prepareStatement("SELECT COALESCE(puntuacion,0) AS puntuacion FROM usuarios WHERE id_usuario=?");
    dashPs.setInt(1, idUsuarioDashboard);
    dashRs = dashPs.executeQuery();
    if (dashRs.next()) puntuacionDashboard = dashRs.getDouble("puntuacion");
    dashRs.close(); dashPs.close(); dashRs = null; dashPs = null;

    if (rolEsAdmin) {
        dashPs = dashConn.prepareStatement("SELECT COUNT(*) FROM usuarios WHERE COALESCE(es_admin,false)=false");
        dashRs = dashPs.executeQuery(); if (dashRs.next()) metrica1 = dashRs.getInt(1); dashRs.close(); dashPs.close(); dashRs=null; dashPs=null;

        dashPs = dashConn.prepareStatement("SELECT COUNT(*) FROM choferes");
        dashRs = dashPs.executeQuery(); if (dashRs.next()) metrica2 = dashRs.getInt(1); dashRs.close(); dashPs.close(); dashRs=null; dashPs=null;

        dashPs = dashConn.prepareStatement("SELECT COUNT(*) FROM vehiculos");
        dashRs = dashPs.executeQuery(); if (dashRs.next()) metrica3 = dashRs.getInt(1); dashRs.close(); dashPs.close(); dashRs=null; dashPs=null;

        dashPs = dashConn.prepareStatement("SELECT COUNT(*) FROM pedidos p JOIN estados_pedido e ON e.id_estado_pedido=p.id_estado_pedido WHERE UPPER(e.nombre_estado) NOT IN ('PAGADO','CANCELADO')");
        dashRs = dashPs.executeQuery(); if (dashRs.next()) metrica4 = dashRs.getInt(1); dashRs.close(); dashPs.close(); dashRs=null; dashPs=null;

        dashPs = dashConn.prepareStatement("SELECT COALESCE(SUM(p.precio_estimado),0) FROM pedidos p JOIN estados_pedido e ON e.id_estado_pedido=p.id_estado_pedido WHERE UPPER(e.nombre_estado)='PAGADO'");
        dashRs = dashPs.executeQuery(); if (dashRs.next()) montoDashboard = dashRs.getBigDecimal(1); dashRs.close(); dashPs.close(); dashRs=null; dashPs=null;

        dashPs = dashConn.prepareStatement(
            "SELECT p.id_pedido, e.nombre_estado, p.fecha_creacion, " +
            "COALESCE(co.nombre_ciudad,'Origen') AS origen, COALESCE(cd.nombre_ciudad,'Destino') AS destino " +
            "FROM pedidos p JOIN estados_pedido e ON e.id_estado_pedido=p.id_estado_pedido " +
            "LEFT JOIN ciudades co ON co.id_ciudad=p.origen_ciudad LEFT JOIN ciudades cd ON cd.id_ciudad=p.destino_ciudad " +
            "ORDER BY p.fecha_creacion DESC, p.id_pedido DESC LIMIT 1");
        dashRs = dashPs.executeQuery();
        if (dashRs.next()) {
            ultimoTitulo = "Pedido #" + dashRs.getInt("id_pedido") + " · " + dashRs.getString("origen") + " → " + dashRs.getString("destino");
            ultimoSubtitulo = "Último pedido registrado en la plataforma.";
            ultimoEstado = dashRs.getString("nombre_estado");
            Timestamp f = dashRs.getTimestamp("fecha_creacion"); if (f != null) ultimoFecha = new java.text.SimpleDateFormat("dd/MM/yyyy HH:mm").format(f);
            ultimoLink = "mis_pedidos_cliente.jsp";
        }
    } else if ("CHOFER".equals(modoActual)) {
        dashPs = dashConn.prepareStatement("SELECT COUNT(*) FROM pedidos p JOIN estados_pedido e ON e.id_estado_pedido=p.id_estado_pedido WHERE UPPER(e.nombre_estado)='SOLICITADO' AND p.id_chofer IS NULL");
        dashRs = dashPs.executeQuery(); if (dashRs.next()) metrica1 = dashRs.getInt(1); dashRs.close(); dashPs.close(); dashRs=null; dashPs=null;

        dashPs = dashConn.prepareStatement("SELECT COUNT(*) FROM pedidos WHERE id_chofer=? AND (id_estado_pedido IN (4,5,3) OR (id_estado_pedido=8 AND fecha_fin_envio IS NULL))");
        dashPs.setInt(1,idUsuarioDashboard); dashRs = dashPs.executeQuery(); if (dashRs.next()) metrica2 = dashRs.getInt(1); dashRs.close(); dashPs.close(); dashRs=null; dashPs=null;

        dashPs = dashConn.prepareStatement(
            "SELECT p.id_pedido, p.fecha_hora_envio, e.nombre_estado FROM pedidos p " +
            "JOIN estados_pedido e ON e.id_estado_pedido=p.id_estado_pedido " +
            "WHERE p.id_chofer=? AND (p.id_estado_pedido IN (4,5,3) OR (p.id_estado_pedido=8 AND p.fecha_fin_envio IS NULL)) " +
            "ORDER BY CASE WHEN p.id_estado_pedido IN (5,3,8) THEN 0 ELSE 1 END, p.fecha_hora_envio ASC, p.id_pedido ASC LIMIT 1");
        dashPs.setInt(1,idUsuarioDashboard); dashRs = dashPs.executeQuery();
        if (dashRs.next()) {
            proximoViajeDashboard = "Pedido #" + dashRs.getInt("id_pedido") + " · " + dashRs.getString("nombre_estado");
            Timestamp pf = dashRs.getTimestamp("fecha_hora_envio");
            if (pf != null) proximoFechaDashboard = new java.text.SimpleDateFormat("dd/MM/yyyy HH:mm").format(pf);
        }
        dashRs.close(); dashPs.close(); dashRs=null; dashPs=null;

        dashPs = dashConn.prepareStatement("SELECT COUNT(*) FROM vehiculos WHERE id_chofer=?");
        dashPs.setInt(1,idUsuarioDashboard); dashRs = dashPs.executeQuery(); if (dashRs.next()) metrica3 = dashRs.getInt(1); dashRs.close(); dashPs.close(); dashRs=null; dashPs=null;

        dashPs = dashConn.prepareStatement("SELECT COUNT(*) FROM pedidos p JOIN estados_pedido e ON e.id_estado_pedido=p.id_estado_pedido WHERE p.id_chofer=? AND UPPER(e.nombre_estado)='PAGADO'");
        dashPs.setInt(1,idUsuarioDashboard); dashRs = dashPs.executeQuery(); if (dashRs.next()) metrica4 = dashRs.getInt(1); dashRs.close(); dashPs.close(); dashRs=null; dashPs=null;

        dashPs = dashConn.prepareStatement(
            "SELECT p.id_pedido, e.nombre_estado, COALESCE(p.fecha_fin_envio,p.fecha_creacion) AS fecha, " +
            "COALESCE(co.nombre_ciudad,'Origen') AS origen, COALESCE(cd.nombre_ciudad,'Destino') AS destino " +
            "FROM pedidos p JOIN estados_pedido e ON e.id_estado_pedido=p.id_estado_pedido " +
            "LEFT JOIN ciudades co ON co.id_ciudad=p.origen_ciudad LEFT JOIN ciudades cd ON cd.id_ciudad=p.destino_ciudad " +
            "WHERE p.id_chofer=? ORDER BY COALESCE(p.fecha_fin_envio,p.fecha_creacion) DESC, p.id_pedido DESC LIMIT 1");
        dashPs.setInt(1,idUsuarioDashboard); dashRs = dashPs.executeQuery();
        if (dashRs.next()) {
            ultimoTitulo = "Envío #" + dashRs.getInt("id_pedido") + " · " + dashRs.getString("origen") + " → " + dashRs.getString("destino");
            ultimoSubtitulo = "Tu actividad de transporte más reciente.";
            ultimoEstado = dashRs.getString("nombre_estado");
            Timestamp f = dashRs.getTimestamp("fecha"); if (f != null) ultimoFecha = new java.text.SimpleDateFormat("dd/MM/yyyy HH:mm").format(f);
            ultimoLink = "mis_envios_chofer.jsp";
        }
    } else {
        dashPs = dashConn.prepareStatement("SELECT COUNT(*) FROM pedidos p JOIN estados_pedido e ON e.id_estado_pedido=p.id_estado_pedido WHERE p.id_cliente=? AND UPPER(e.nombre_estado) NOT IN ('PAGADO','CANCELADO')");
        dashPs.setInt(1,idUsuarioDashboard); dashRs = dashPs.executeQuery(); if (dashRs.next()) metrica1 = dashRs.getInt(1); dashRs.close(); dashPs.close(); dashRs=null; dashPs=null;

        dashPs = dashConn.prepareStatement("SELECT COUNT(*) FROM pedidos p JOIN estados_pedido e ON e.id_estado_pedido=p.id_estado_pedido WHERE p.id_cliente=? AND UPPER(e.nombre_estado)='PAGADO'");
        dashPs.setInt(1,idUsuarioDashboard); dashRs = dashPs.executeQuery(); if (dashRs.next()) metrica2 = dashRs.getInt(1); dashRs.close(); dashPs.close(); dashRs=null; dashPs=null;

        dashPs = dashConn.prepareStatement("SELECT COUNT(*) FROM pedidos WHERE id_cliente=?");
        dashPs.setInt(1,idUsuarioDashboard); dashRs = dashPs.executeQuery(); if (dashRs.next()) metrica3 = dashRs.getInt(1); dashRs.close(); dashPs.close(); dashRs=null; dashPs=null;

        dashPs = dashConn.prepareStatement("SELECT COALESCE(SUM(p.precio_estimado),0) FROM pedidos p JOIN estados_pedido e ON e.id_estado_pedido=p.id_estado_pedido WHERE p.id_cliente=? AND UPPER(e.nombre_estado)='PAGADO'");
        dashPs.setInt(1,idUsuarioDashboard); dashRs = dashPs.executeQuery(); if (dashRs.next()) montoDashboard = dashRs.getBigDecimal(1); dashRs.close(); dashPs.close(); dashRs=null; dashPs=null;

        dashPs = dashConn.prepareStatement(
            "SELECT p.id_pedido, e.nombre_estado, p.fecha_creacion, " +
            "COALESCE(co.nombre_ciudad,'Origen') AS origen, COALESCE(cd.nombre_ciudad,'Destino') AS destino " +
            "FROM pedidos p JOIN estados_pedido e ON e.id_estado_pedido=p.id_estado_pedido " +
            "LEFT JOIN ciudades co ON co.id_ciudad=p.origen_ciudad LEFT JOIN ciudades cd ON cd.id_ciudad=p.destino_ciudad " +
            "WHERE p.id_cliente=? ORDER BY p.fecha_creacion DESC, p.id_pedido DESC LIMIT 1");
        dashPs.setInt(1,idUsuarioDashboard); dashRs = dashPs.executeQuery();
        if (dashRs.next()) {
            ultimoTitulo = "Pedido #" + dashRs.getInt("id_pedido") + " · " + dashRs.getString("origen") + " → " + dashRs.getString("destino");
            ultimoSubtitulo = "Tu solicitud más reciente.";
            ultimoEstado = dashRs.getString("nombre_estado");
            Timestamp f = dashRs.getTimestamp("fecha_creacion"); if (f != null) ultimoFecha = new java.text.SimpleDateFormat("dd/MM/yyyy HH:mm").format(f);
            ultimoLink = "mis_pedidos_cliente.jsp";
        }
    }
} catch (Exception ex) {
    dashboardDbOk = false;
    dashboardDbError = ex.getMessage() != null ? ex.getMessage() : "No se pudieron cargar las estadísticas.";
} finally {
    try { if (dashRs != null) dashRs.close(); } catch(Exception ignore) {}
    try { if (dashPs != null) dashPs.close(); } catch(Exception ignore) {}
    try { if (dashConn != null && !dashConn.isClosed()) dashConn.close(); } catch(Exception ignore) {}
}
DecimalFormat formatoGs = new DecimalFormat("#,##0");
String nombreDashboard = String.valueOf(sesion.getAttribute("user"));
String acceso = request.getParameter("acceso");
String estadoCss = "estado-neutral";
String estUpper = ultimoEstado == null ? "" : ultimoEstado.toUpperCase();
if ("PAGADO".equals(estUpper)) estadoCss="estado-ok";
else if ("CANCELADO".equals(estUpper)) estadoCss="estado-danger";
else if ("EN CURSO".equals(estUpper) || "EN_DESTINO".equals(estUpper)) estadoCss="estado-progress";
else if ("ACEPTADO".equals(estUpper) || "CONFIRMADO".equals(estUpper)) estadoCss="estado-info";
else if ("SOLICITADO".equals(estUpper)) estadoCss="estado-wait";
%>
<style>
:root{--fx-amber:#f2a51a;--fx-amber-dark:#d98a00;--fx-ink:#252a30;--fx-muted:#737b84;--fx-bg:#f4f5f6;--fx-card:#fff;}
.content-wrapper{background:var(--fx-bg)}
.fx-hero{position:relative;overflow:hidden;border-radius:24px;background:linear-gradient(125deg,#24292f 0%,#343b43 100%);color:#fff;padding:30px 34px;margin-bottom:24px;box-shadow:0 16px 36px rgba(28,34,39,.12)}
.fx-hero:after{content:"";position:absolute;width:280px;height:280px;border-radius:50%;background:rgba(242,165,26,.13);right:-85px;top:-125px}
.fx-hero .eyebrow{display:inline-flex;align-items:center;gap:8px;padding:6px 11px;border-radius:999px;background:rgba(255,255,255,.09);font-size:12px;font-weight:700;letter-spacing:.06em;text-transform:uppercase;color:#f4c96e}
.fx-hero h1{font-size:31px;font-weight:700;margin:12px 0 6px}.fx-hero p{color:#cbd0d5;margin:0;max-width:700px}.fx-hero .hero-icon{position:absolute;right:42px;bottom:24px;font-size:76px;color:rgba(255,255,255,.08)}
.fx-grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:17px;margin-bottom:22px}
.fx-stat{position:relative;background:var(--fx-card);border:1px solid #e7e9eb;border-radius:19px;padding:20px;min-height:137px;box-shadow:0 7px 22px rgba(31,36,41,.055);transition:.2s}.fx-stat:hover{transform:translateY(-2px);box-shadow:0 12px 28px rgba(31,36,41,.09)}
.fx-stat .stat-icon{width:43px;height:43px;border-radius:13px;display:grid;place-items:center;background:#fff6e3;color:#c97800;font-size:19px;margin-bottom:14px}.fx-stat .stat-value{font-size:29px;font-weight:700;line-height:1;color:var(--fx-ink)}.fx-stat .stat-label{margin-top:7px;color:var(--fx-muted);font-size:14px}.fx-stat .corner{position:absolute;right:17px;top:17px;font-size:12px;color:#adb3b8}
.fx-row{display:grid;grid-template-columns:minmax(0,1.35fr) minmax(300px,.65fr);gap:19px;margin-bottom:22px}
.fx-panel{background:#fff;border:1px solid #e6e8ea;border-radius:20px;box-shadow:0 7px 22px rgba(31,36,41,.05);overflow:hidden}.fx-panel-head{padding:19px 21px;border-bottom:1px solid #edf0f1;display:flex;align-items:center;justify-content:space-between}.fx-panel-head h3{font-size:17px;font-weight:700;margin:0}.fx-panel-body{padding:21px}
.action-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px}.fx-action{display:flex;align-items:center;gap:13px;padding:15px;border-radius:15px;border:1px solid #e6e9eb;color:var(--fx-ink);background:#fff;transition:.18s}.fx-action:hover{text-decoration:none;color:var(--fx-ink);border-color:#efbf67;background:#fffaf0;transform:translateY(-1px)}.fx-action .aicon{width:41px;height:41px;flex:0 0 41px;border-radius:12px;display:grid;place-items:center;background:#f5f6f7;color:#59616a}.fx-action strong{display:block;font-size:14px}.fx-action small{color:#899098;display:block;line-height:1.2;margin-top:2px}
.activity-card{border:1px solid #e9ebed;border-radius:16px;padding:17px}.activity-route{font-weight:700;color:#2c3137;font-size:15px}.activity-meta{color:#7c848c;font-size:13px;margin-top:6px}.estado-pill{display:inline-flex;align-items:center;padding:6px 10px;border-radius:999px;font-size:11px;font-weight:700;letter-spacing:.035em}.estado-ok{background:#eaf8ef;color:#27824b}.estado-danger{background:#fdecec;color:#b93c3c}.estado-progress{background:#fff4db;color:#9e6600}.estado-info{background:#eaf3ff;color:#3275b8}.estado-wait{background:#f3efff;color:#6f55a8}.estado-neutral{background:#eef1f3;color:#687078}
.rating-box{text-align:center;padding:8px 0 3px}.rating-number{font-size:42px;font-weight:700;color:#2c3137}.rating-stars{color:#f2a51a;letter-spacing:2px;margin:4px 0}.rating-box p{color:#7c848c;font-size:13px;margin:7px 0 0}
.fx-money{font-size:24px!important}.fx-btn{display:inline-flex;align-items:center;justify-content:center;gap:7px;border-radius:11px;padding:9px 13px;font-weight:600}.fx-btn-amber{background:var(--fx-amber);color:#272b30}.fx-btn-amber:hover{background:var(--fx-amber-dark);color:#fff;text-decoration:none}.fx-btn-outline{border:1px solid #d7dade;color:#555d65;background:#fff}.fx-btn-outline:hover{background:#f5f6f7;color:#333;text-decoration:none}
.admin-shortcuts{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:12px}.admin-shortcuts .fx-action{min-height:72px}
@media(max-width:1100px){.fx-grid{grid-template-columns:repeat(2,1fr)}.fx-row{grid-template-columns:1fr}.admin-shortcuts{grid-template-columns:repeat(2,1fr)}}
@media(max-width:650px){.fx-grid{grid-template-columns:1fr}.action-grid,.admin-shortcuts{grid-template-columns:1fr}.fx-hero{padding:24px}.fx-hero h1{font-size:26px}.fx-hero .hero-icon{display:none}}
</style>
<div class="content-wrapper">
  <div class="content-header pb-1"><div class="container-fluid"><div class="row"><div class="col-12"><span class="text-muted small">FLETEX / Inicio</span></div></div></div></div>
  <div class="content pt-2"><div class="container-fluid">

    <% if (acceso != null) { %>
      <div class="alert alert-warning alert-dismissible fade show" style="border-radius:14px"><button type="button" class="close" data-dismiss="alert">&times;</button><i class="fas fa-lock mr-2"></i>
        <% if ("modo_chofer".equals(acceso)) { %>Debes iniciar en modo chofer para acceder a esa opción.
        <% } else if ("modo_cliente".equals(acceso)) { %>Primero vuelve al modo cliente para acceder a esa opción.
        <% } else if ("solo_admin".equals(acceso)) { %>La cuenta administradora solo puede utilizar funciones administrativas.
        <% } else { %>No tienes permiso para acceder a esa sección.<% } %>
      </div>
    <% } %>
    <% if (!dashboardDbOk) { %>
      <div class="alert alert-warning" style="border-radius:14px"><i class="fas fa-exclamation-triangle mr-2"></i>El panel abrió correctamente, pero algunas estadísticas no pudieron cargarse.</div>
    <% } %>

    <section class="fx-hero">
      <span class="eyebrow"><i class="fas fa-circle" style="font-size:7px"></i>
        <% if (rolEsAdmin) { %>Panel administrativo<% } else if ("CHOFER".equals(modoActual)) { %>Modo chofer<% } else { %>Modo cliente<% } %>
      </span>
      <h1>Hola, <%= nombreDashboard %> 👋</h1>
      <p>
        <% if (rolEsAdmin) { %>Resumen de actividad y accesos de administración de FLETEX.
        <% } else if ("CHOFER".equals(modoActual)) { %>Revisa solicitudes disponibles, tus envíos activos y la información principal de tu actividad como chofer.
        <% } else { %>Consulta el estado de tus fletes, revisa tu actividad reciente o crea una nueva solicitud en pocos pasos.<% } %>
      </p>
      <i class="fas fa-truck-moving hero-icon"></i>
    </section>

    <% if (rolEsAdmin) { %>
      <div class="fx-grid">
        <div class="fx-stat"><span class="corner">TOTAL</span><div class="stat-icon"><i class="fas fa-users"></i></div><div class="stat-value"><%=metrica1%></div><div class="stat-label">Clientes registrados</div></div>
        <div class="fx-stat"><span class="corner">TOTAL</span><div class="stat-icon"><i class="fas fa-id-card-alt"></i></div><div class="stat-value"><%=metrica2%></div><div class="stat-label">Choferes registrados</div></div>
        <div class="fx-stat"><span class="corner">FLOTA</span><div class="stat-icon"><i class="fas fa-truck"></i></div><div class="stat-value"><%=metrica3%></div><div class="stat-label">Vehículos registrados</div></div>
        <div class="fx-stat"><span class="corner">AHORA</span><div class="stat-icon"><i class="fas fa-route"></i></div><div class="stat-value"><%=metrica4%></div><div class="stat-label">Pedidos activos</div></div>
      </div>
      <div class="fx-row">
        <section class="fx-panel"><div class="fx-panel-head"><h3><i class="fas fa-bolt mr-2" style="color:#d98a00"></i>Accesos rápidos</h3><span class="text-muted small">Administración</span></div><div class="fx-panel-body">
          <div class="admin-shortcuts">
            <a class="fx-action" href="usuarios.jsp"><span class="aicon"><i class="fas fa-users"></i></span><span><strong>Usuarios</strong><small>Gestionar cuentas</small></span></a>
            <a class="fx-action" href="choferes.jsp"><span class="aicon"><i class="fas fa-id-card"></i></span><span><strong>Choferes</strong><small>Consultar registros</small></span></a>
            <a class="fx-action" href="vehiculos.jsp"><span class="aicon"><i class="fas fa-truck"></i></span><span><strong>Vehículos</strong><small>Administrar flota</small></span></a>
            <a class="fx-action" href="tipos_carga.jsp"><span class="aicon"><i class="fas fa-box-open"></i></span><span><strong>Tipos de carga</strong><small>Tarifas y servicios</small></span></a>
            <a class="fx-action" href="admin_pagos.jsp"><span class="aicon"><i class="fas fa-money-check-alt"></i></span><span><strong>Pagos</strong><small>Verificar pagos de clientes</small></span></a>
            <a class="fx-action" href="admin_liquidaciones.jsp"><span class="aicon"><i class="fas fa-hand-holding-usd"></i></span><span><strong>Liquidaciones</strong><small>Gestionar pagos a choferes</small></span></a>
            <a class="fx-action" href="admin_anulaciones_factura.jsp"><span class="aicon"><i class="fas fa-file-invoice"></i></span><span><strong>Anulaciones</strong><small>Revisar correcciones y reembolsos</small></span></a>
            <a class="fx-action" href="informes_admin.jsp"><span class="aicon"><i class="fas fa-chart-bar"></i></span><span><strong>Informes</strong><small>Generar reportes administrativos</small></span></a>
            <a class="fx-action" href="configuracion_fiscal.jsp"><span class="aicon"><i class="fas fa-file-invoice-dollar"></i></span><span><strong>Facturación</strong><small>Datos fiscales y timbrado</small></span></a>
          </div>
        </div></section>
        <aside class="fx-panel"><div class="fx-panel-head"><h3>Resumen financiero</h3></div><div class="fx-panel-body">
          <div class="text-muted small mb-2">Valor de pedidos pagados</div><div class="stat-value fx-money">Gs. <%=formatoGs.format(montoDashboard)%></div>
          <hr><div class="activity-card"><div class="d-flex justify-content-between align-items-start"><div class="pr-2"><div class="activity-route"><%=ultimoTitulo%></div><div class="activity-meta"><%=ultimoSubtitulo%><% if(!ultimoFecha.isEmpty()) { %><br><i class="far fa-clock mr-1"></i><%=ultimoFecha%><% } %></div></div><span class="estado-pill <%=estadoCss%>"><%=ultimoEstado%></span></div></div>
        </div></aside>
      </div>
    <% } else if ("CHOFER".equals(modoActual)) { %>
      <div class="fx-grid">
        <div class="fx-stat"><span class="corner">NUEVAS</span><div class="stat-icon"><i class="fas fa-clipboard-list"></i></div><div class="stat-value"><%=metrica1%></div><div class="stat-label">Solicitudes disponibles</div></div>
        <div class="fx-stat"><span class="corner">AGENDA</span><div class="stat-icon"><i class="fas fa-calendar-check"></i></div><div class="stat-value"><%=metrica2%><small style="font-size:1rem;color:#888"> / 3</small></div><div class="stat-label">Viajes programados</div></div>
        <div class="fx-stat"><span class="corner">FLOTA</span><div class="stat-icon"><i class="fas fa-truck"></i></div><div class="stat-value"><%=metrica3%></div><div class="stat-label">Mis vehículos</div></div>
        <div class="fx-stat"><span class="corner">HISTORIAL</span><div class="stat-icon"><i class="fas fa-check-circle"></i></div><div class="stat-value"><%=metrica4%></div><div class="stat-label">Servicios completados</div></div>
      </div>
      <div class="fx-row">
        <section class="fx-panel"><div class="fx-panel-head"><h3><i class="fas fa-bolt mr-2" style="color:#d98a00"></i>¿Qué quieres hacer?</h3></div><div class="fx-panel-body"><div class="action-grid">
          <a class="fx-action" href="pedidos_chofer.jsp"><span class="aicon"><i class="fas fa-search-location"></i></span><span><strong>Ver solicitudes</strong><small>Encuentra nuevos servicios</small></span></a>
          <a class="fx-action" href="mis_envios_chofer.jsp"><span class="aicon"><i class="fas fa-route"></i></span><span><strong>Mis envíos</strong><small>Continúa un servicio activo</small></span></a>
          <a class="fx-action" href="agregar_vehiculo.jsp"><span class="aicon"><i class="fas fa-truck"></i></span><span><strong>Agregar vehículo</strong><small>Registra otro vehículo</small></span></a>
          <a class="fx-action" href="controlador/cambiar_modo.jsp?modo=cliente"><span class="aicon"><i class="fas fa-exchange-alt"></i></span><span><strong>Volver como cliente</strong><small>Cambiar de modo</small></span></a>
        </div></div></section>
        <aside class="fx-panel"><div class="fx-panel-head"><h3>Tu perfil de chofer</h3><span class="estado-pill estado-ok">ACTIVO</span></div><div class="fx-panel-body">
          <div class="activity-card mb-3"><div class="text-muted small text-uppercase font-weight-bold">Viaje actual / próximo</div><div class="activity-route"><%=proximoViajeDashboard%></div><% if(!proximoFechaDashboard.isEmpty()) { %><div class="activity-meta"><i class="far fa-clock mr-1"></i><%=proximoFechaDashboard%></div><% } %><div class="mt-2"><span class="estado-pill <%=metrica2>=3?"estado-warn":"estado-ok"%>"><%=metrica2%> / 3 CUPOS</span></div></div>
          <div class="rating-box"><div class="rating-number"><%=String.format(java.util.Locale.US,"%.1f",puntuacionDashboard)%></div><div class="rating-stars"><i class="fas fa-star"></i><i class="fas fa-star"></i><i class="fas fa-star"></i><i class="fas fa-star"></i><i class="fas fa-star"></i></div><p>Puntuación registrada en Fletex</p></div>
          <hr><div class="activity-card"><div class="activity-route"><%=ultimoTitulo%></div><div class="activity-meta"><%=ultimoSubtitulo%><% if(!ultimoFecha.isEmpty()) { %><br><i class="far fa-clock mr-1"></i><%=ultimoFecha%><% } %></div><div class="mt-2"><span class="estado-pill <%=estadoCss%>"><%=ultimoEstado%></span></div></div>
        </div></aside>
      </div>
    <% } else { %>
      <div class="fx-grid">
        <div class="fx-stat"><span class="corner">AHORA</span><div class="stat-icon"><i class="fas fa-route"></i></div><div class="stat-value"><%=metrica1%></div><div class="stat-label">Pedidos activos</div></div>
        <div class="fx-stat"><span class="corner">HISTORIAL</span><div class="stat-icon"><i class="fas fa-check-circle"></i></div><div class="stat-value"><%=metrica2%></div><div class="stat-label">Fletes completados</div></div>
        <div class="fx-stat"><span class="corner">TOTAL</span><div class="stat-icon"><i class="fas fa-box"></i></div><div class="stat-value"><%=metrica3%></div><div class="stat-label">Solicitudes realizadas</div></div>
        <div class="fx-stat"><span class="corner">PAGADOS</span><div class="stat-icon"><i class="fas fa-wallet"></i></div><div class="stat-value fx-money">Gs. <%=formatoGs.format(montoDashboard)%></div><div class="stat-label">Total en servicios</div></div>
      </div>
      <div class="fx-row">
        <section class="fx-panel"><div class="fx-panel-head"><h3><i class="fas fa-bolt mr-2" style="color:#d98a00"></i>Accesos rápidos</h3></div><div class="fx-panel-body"><div class="action-grid">
          <a class="fx-action" href="vistacabeceradetalle.jsp"><span class="aicon"><i class="fas fa-plus-circle"></i></span><span><strong>Realizar pedido</strong><small>Solicita un nuevo flete</small></span></a>
          <a class="fx-action" href="mis_pedidos_cliente.jsp"><span class="aicon"><i class="fas fa-map-marked-alt"></i></span><span><strong>Mis envíos</strong><small>Consulta y sigue tus pedidos</small></span></a>
          <a class="fx-action" href="solicitudes_factura.jsp"><span class="aicon"><i class="fas fa-file-invoice-dollar"></i></span><span><strong>Mis facturas</strong><small>Correcciones, anulaciones y reembolsos</small></span></a>
          <% if (rolEsChofer) { %>
          <a class="fx-action" href="controlador/cambiar_modo.jsp?modo=chofer"><span class="aicon"><i class="fas fa-id-card-alt"></i></span><span><strong>Iniciar como chofer</strong><small>Cambia a tu panel de trabajo</small></span></a>
          <% } else { %>
          <a class="fx-action" href="convertirse_chofer.jsp"><span class="aicon"><i class="fas fa-user-plus"></i></span><span><strong>Convertirse en chofer</strong><small>Habilita tu perfil para transportar</small></span></a>
          <% } %>
          <a class="fx-action" href="logout.jsp"><span class="aicon"><i class="fas fa-sign-out-alt"></i></span><span><strong>Cerrar sesión</strong><small>Salir de tu cuenta</small></span></a>
        </div></div></section>
        <aside class="fx-panel"><div class="fx-panel-head"><h3>Actividad reciente</h3><a href="mis_pedidos_cliente.jsp" class="small text-muted">Ver todos</a></div><div class="fx-panel-body">
          <div class="activity-card"><div class="d-flex justify-content-between align-items-start"><div class="pr-2"><div class="activity-route"><%=ultimoTitulo%></div><div class="activity-meta"><%=ultimoSubtitulo%><% if(!ultimoFecha.isEmpty()) { %><br><i class="far fa-clock mr-1"></i><%=ultimoFecha%><% } %></div></div><span class="estado-pill <%=estadoCss%>"><%=ultimoEstado%></span></div><% if(!"#".equals(ultimoLink)) { %><div class="mt-3"><a class="fx-btn fx-btn-outline" href="<%=ultimoLink%>"><i class="fas fa-arrow-right"></i> Ver mis envíos</a></div><% } %></div>
          <div class="mt-3 text-center text-muted small"><i class="fas fa-star mr-1" style="color:#f2a51a"></i>Tu puntuación actual: <strong><%=String.format(java.util.Locale.US,"%.1f",puntuacionDashboard)%></strong></div>
        </div></aside>
      </div>
    <% } %>
  </div></div>
</div>
<%@include file="footer.jsp"%>
