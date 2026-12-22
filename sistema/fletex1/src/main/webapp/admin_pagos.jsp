<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%!
String h(String s){if(s==null)return "";return s.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;").replace("'","&#39;");}
String gs(java.math.BigDecimal n){if(n==null)return "0";return String.format(new java.util.Locale("es","PY"),"%,.0f",n);}
%>
<%
HttpSession sa=request.getSession(false);
if(sa==null || !"1".equals(String.valueOf(sa.getAttribute("logueado"))) || !Boolean.TRUE.equals(sa.getAttribute("es_admin"))){response.sendRedirect("dashboard.jsp?acceso=denegado");return;}
String filtro=request.getParameter("estado");if(filtro==null)filtro="EN_VERIFICACION";
java.util.Set<String> permitidos=new java.util.HashSet<String>(java.util.Arrays.asList("TODOS","PENDIENTE","EN_VERIFICACION","CONFIRMADO","RECHAZADO"));if(!permitidos.contains(filtro))filtro="EN_VERIFICACION";
String msg=(String)sa.getAttribute("admin_pago_mensaje"), mt=(String)sa.getAttribute("admin_pago_tipo");sa.removeAttribute("admin_pago_mensaje");sa.removeAttribute("admin_pago_tipo");
%>
<!DOCTYPE html><html lang="es"><head><meta charset="UTF-8"><title>Pagos - FLETEX</title><%@include file="header.jsp"%>
<style>.pay-card{border:0;border-radius:16px;box-shadow:0 8px 24px rgba(0,0,0,.08)}.money{font-weight:800}.badge-EN_VERIFICACION{background:#17a2b8;color:#fff}.badge-CONFIRMADO{background:#28a745;color:#fff}.badge-RECHAZADO{background:#dc3545;color:#fff}.badge-PENDIENTE{background:#6c757d;color:#fff}.ref{font-family:monospace;font-size:.95rem}.table td,.table th{vertical-align:middle}</style></head>
<body class="hold-transition sidebar-mini"><div class="wrapper"><div class="content-wrapper"><section class="content-header"><div class="container-fluid"><div class="d-flex justify-content-between align-items-center"><div><h1>Pagos de clientes</h1><p class="text-muted mb-0">Verifica las transferencias informadas a FLETEX.</p></div><i class="fas fa-money-check-alt fa-2x text-warning"></i></div></div></section>
<section class="content"><div class="container-fluid">
<%if(msg!=null){%><div class="alert alert-<%="ok".equals(mt)?"success":"danger"%>"><%=h(msg)%></div><%}%>
<div class="card pay-card"><div class="card-body">
<div class="mb-3"><a class="btn btn-warning" target="_blank" href="controlador/reporte_admin.jsp?tipo=pagos_general"><i class="fas fa-file-pdf mr-1"></i> Reporte PDF financiero</a></div>
<div class="btn-group mb-3" role="group">
<%String[][] fs={{"EN_VERIFICACION","En verificación"},{"CONFIRMADO","Confirmados"},{"RECHAZADO","Rechazados"},{"TODOS","Todos"}};for(String[] f:fs){%><a class="btn btn-<%=f[0].equals(filtro)?"dark":"outline-secondary"%>" href="admin_pagos.jsp?estado=<%=f[0]%>"><%=f[1]%></a><%}%>
</div>
<div class="table-responsive"><table class="table table-hover"><thead><tr><th>Pedido</th><th>Cliente</th><th>Total</th><th>FLETEX 30%</th><th>Chofer 70%</th><th>N.º operación</th><th>Informado</th><th>Estado</th><th>Factura</th><th>Acción</th></tr></thead><tbody>
<%
Connection c=null;PreparedStatement ps=null;ResultSet rs=null;boolean alguno=false;
try{Class.forName("org.postgresql.Driver");c=com.mycompany.fletex1.util.ConexionDB.getConnection();
String sql="SELECT pg.id_pago,pg.id_pedido,pg.monto_total,pg.monto_comision,pg.monto_chofer,pg.estado,pg.referencia_transferencia,pg.fecha_informado,u.nombre,u.apellido,f.numero_factura FROM pagos pg JOIN usuarios u ON u.id_usuario=pg.id_cliente LEFT JOIN LATERAL (SELECT fx.numero_factura FROM facturas fx WHERE fx.id_pago=pg.id_pago AND fx.estado='EMITIDA' ORDER BY fx.id_factura DESC LIMIT 1) f ON TRUE"+("TODOS".equals(filtro)?"":" WHERE pg.estado=?")+" ORDER BY COALESCE(pg.fecha_informado,pg.fecha_creacion) DESC,pg.id_pago DESC";
ps=c.prepareStatement(sql);if(!"TODOS".equals(filtro))ps.setString(1,filtro);rs=ps.executeQuery();while(rs.next()){alguno=true;String est=rs.getString("estado");%>
<tr><td><strong>#<%=rs.getInt("id_pedido")%></strong></td><td><%=h(rs.getString("nombre")+" "+rs.getString("apellido"))%></td><td class="money"><%=gs(rs.getBigDecimal("monto_total"))%> Gs.</td><td><%=gs(rs.getBigDecimal("monto_comision"))%> Gs.</td><td class="money"><%=gs(rs.getBigDecimal("monto_chofer"))%> Gs.</td><td class="ref"><%=h(rs.getString("referencia_transferencia"))%></td><td><%=rs.getTimestamp("fecha_informado")!=null?rs.getTimestamp("fecha_informado").toString().substring(0,16):"-"%></td><td><span class="badge badge-<%=est%>"><%=h(est.replace('_',' '))%></span></td><td class="ref"><%=rs.getString("numero_factura")!=null?h(rs.getString("numero_factura")):"-"%></td><td>
<%if("EN_VERIFICACION".equals(est)){%><form method="post" action="controlador/admin_pagos.jsp" class="d-inline" onsubmit="return fletexConfirmForm(this, '¿Confirmar que FLETEX recibió esta transferencia?');"><input type="hidden" name="idpago" value="<%=rs.getInt("id_pago")%>"><input type="hidden" name="accion" value="confirmar"><button class="btn btn-success btn-sm"><i class="fas fa-check"></i> Confirmar</button></form> <form method="post" action="controlador/admin_pagos.jsp" class="d-inline" onsubmit="return fletexConfirmForm(this, '¿Rechazar esta transferencia? El cliente podrá informar una nueva.');"><input type="hidden" name="idpago" value="<%=rs.getInt("id_pago")%>"><input type="hidden" name="accion" value="rechazar"><button class="btn btn-outline-danger btn-sm"><i class="fas fa-times"></i> Rechazar</button></form><%}else{%><span class="text-muted">Sin acciones</span><%}%>
</td></tr>
<%}}catch(Exception e){%><tr><td colspan="10" class="text-danger">No se pudieron cargar los pagos: <%=h(e.getMessage())%></td></tr><%}finally{try{if(rs!=null)rs.close();}catch(Exception e){}try{if(ps!=null)ps.close();}catch(Exception e){}try{if(c!=null)c.close();}catch(Exception e){}}
if(!alguno){%><tr><td colspan="10" class="text-center text-muted py-4">No hay pagos en esta categoría.</td></tr><%}%>
</tbody></table></div></div></div></div></section></div><%@include file="footer.jsp"%></div></body></html>
