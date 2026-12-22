<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%!
String he(String s){if(s==null)return "";return s.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;").replace("'","&#39;");}
%>
<%
HttpSession sa=request.getSession(false);
if(sa==null || !"1".equals(String.valueOf(sa.getAttribute("logueado"))) || !Boolean.TRUE.equals(sa.getAttribute("es_admin"))){response.sendRedirect("dashboard.jsp?acceso=denegado");return;}
java.util.List<String[]> usuarios=new java.util.ArrayList<String[]>();
java.util.List<String[]> choferes=new java.util.ArrayList<String[]>();
java.util.List<String[]> vehiculos=new java.util.ArrayList<String[]>();
java.util.List<String[]> pedidosEsp=new java.util.ArrayList<String[]>();
java.util.List<String[]> pagosEsp=new java.util.ArrayList<String[]>();
java.util.List<String[]> facturasEsp=new java.util.ArrayList<String[]>();
String error=null;
try{
 Class.forName("org.postgresql.Driver");
 try(Connection cn=com.mycompany.fletex1.util.ConexionDB.getConnection()){
  try(PreparedStatement ps=cn.prepareStatement("SELECT id_usuario, nombre||' '||apellido, COALESCE(documento,'Sin documento'), email FROM usuarios ORDER BY nombre,apellido");ResultSet rs=ps.executeQuery()){
   while(rs.next())usuarios.add(new String[]{rs.getString(1),rs.getString(2),rs.getString(3),rs.getString(4)});
  }
  try(PreparedStatement ps=cn.prepareStatement("SELECT ch.id_chofer,u.nombre||' '||u.apellido,COALESCE(u.documento,'Sin documento'),COALESCE(ch.licencia,'Sin licencia') FROM choferes ch JOIN usuarios u ON u.id_usuario=ch.id_chofer ORDER BY u.nombre,u.apellido");ResultSet rs=ps.executeQuery()){
   while(rs.next())choferes.add(new String[]{rs.getString(1),rs.getString(2),rs.getString(3),rs.getString(4)});
  }
  try(PreparedStatement ps=cn.prepareStatement("SELECT v.id_vehiculo, COALESCE(m.nombre_marca,'')||' '||COALESCE(mo.nombre_modelo,''), v.chapa, u.nombre||' '||u.apellido FROM vehiculos v JOIN choferes ch ON ch.id_chofer=v.id_chofer JOIN usuarios u ON u.id_usuario=ch.id_chofer LEFT JOIN marcas_vehiculo m ON m.id_marca=v.id_marca LEFT JOIN modelos_vehiculo mo ON mo.id_modelo=v.id_modelo ORDER BY u.nombre,u.apellido,v.id_vehiculo");ResultSet rs=ps.executeQuery()){
   while(rs.next())vehiculos.add(new String[]{rs.getString(1),rs.getString(2).trim(),rs.getString(3),rs.getString(4)});
  }
  try(PreparedStatement ps=cn.prepareStatement("SELECT p.id_pedido,to_char(p.fecha_hora_envio,'DD/MM/YYYY HH24:MI'),u.nombre||' '||u.apellido,ep.nombre_estado,to_char(p.fecha_hora_envio::date,'YYYY-MM-DD') FROM pedidos p JOIN usuarios u ON u.id_usuario=p.id_cliente JOIN estados_pedido ep ON ep.id_estado_pedido=p.id_estado_pedido ORDER BY p.id_pedido DESC");ResultSet rs=ps.executeQuery()){while(rs.next())pedidosEsp.add(new String[]{rs.getString(1),rs.getString(2),rs.getString(3),rs.getString(4),rs.getString(5)});}
  try(PreparedStatement ps=cn.prepareStatement("SELECT pg.id_pago,pg.id_pedido,u.nombre||' '||u.apellido,pg.estado,COALESCE(pg.monto_total,0)::text,to_char(COALESCE(pg.fecha_confirmacion,pg.fecha_informado,pg.fecha_creacion)::date,'YYYY-MM-DD') FROM pagos pg JOIN usuarios u ON u.id_usuario=pg.id_cliente ORDER BY pg.id_pago DESC");ResultSet rs=ps.executeQuery()){while(rs.next())pagosEsp.add(new String[]{rs.getString(1),rs.getString(2),rs.getString(3),rs.getString(4),rs.getString(5),rs.getString(6)});}
  try(PreparedStatement ps=cn.prepareStatement("SELECT f.id_factura,f.numero_factura,to_char(f.fecha_emision,'DD/MM/YYYY HH24:MI'),u.nombre||' '||u.apellido,COALESCE(f.total,0)::text,f.estado,to_char(f.fecha_emision::date,'YYYY-MM-DD') FROM facturas f JOIN usuarios u ON u.id_usuario=f.id_cliente ORDER BY f.id_factura DESC");ResultSet rs=ps.executeQuery()){while(rs.next())facturasEsp.add(new String[]{rs.getString(1),rs.getString(2),rs.getString(3),rs.getString(4),rs.getString(5),rs.getString(6),rs.getString(7)});}


 }
}catch(Exception e){error=e.getMessage();}
%>
<!DOCTYPE html><html lang="es"><head><meta charset="UTF-8"><title>Informes específicos - FLETEX</title><%@include file="header.jsp"%>
<style>
.report-hero{background:linear-gradient(135deg,#171717,#2c2c2c);border-radius:22px;padding:28px 30px;color:#fff;box-shadow:0 14px 35px rgba(0,0,0,.14);position:relative;overflow:hidden}.report-hero:after{content:"";position:absolute;width:210px;height:210px;border-radius:50%;background:rgba(255,193,7,.14);right:-55px;top:-85px}.report-hero .eyebrow{color:#ffc107;font-weight:800;letter-spacing:.08em;font-size:.78rem}.report-hero h1{font-weight:800;margin:4px 0 7px}.report-hero p{color:#d5d5d5;margin:0;max-width:800px}.nav-switch{display:inline-flex;background:#eceff2;padding:4px;border-radius:12px}.nav-switch a{padding:8px 14px;border-radius:9px;color:#555;font-weight:700}.nav-switch a.active{background:#1d1d1d;color:#fff;box-shadow:0 3px 8px rgba(0,0,0,.15)}
.report-card{border:0;border-radius:18px;box-shadow:0 8px 25px rgba(0,0,0,.08);overflow:hidden}.report-card .card-header{background:#fff;border-bottom:1px solid #eee;padding:20px 22px}.report-card .card-title{font-weight:800;color:#202020}.report-icon{width:45px;height:45px;border-radius:13px;background:#fff4cc;color:#ad7c00;display:flex;align-items:center;justify-content:center;font-size:1.15rem}.record-tabs{border-bottom:0;gap:8px}.record-tabs .nav-link{border:0;border-radius:11px;background:#f1f2f4;color:#555;font-weight:800;padding:10px 16px}.record-tabs .nav-link.active{background:#ffc107;color:#1d1d1d}.table thead th{background:#242424;color:#fff;border:0;font-size:.78rem;text-transform:uppercase;letter-spacing:.04em;vertical-align:middle}.table td{vertical-align:middle}.table-hover tbody tr:hover{background:#fffaf0}.btn-specific{background:#ffc107;border-color:#ffc107;color:#1b1b1b;font-weight:800;border-radius:9px;white-space:nowrap}.btn-specific:hover{background:#e2aa00;border-color:#e2aa00;color:#111}.search-box{max-width:310px;position:relative}.search-box i{position:absolute;left:14px;top:13px;color:#999}.search-box input{padding-left:38px;border-radius:10px}.badge-doc{background:#f1f2f4;color:#444;padding:6px 9px;border-radius:8px;font-weight:600}.count-pill{background:#fff4cc;color:#8b6500;border-radius:999px;padding:6px 10px;font-size:.78rem;font-weight:800}.empty-row{text-align:center;color:#888;padding:28px!important}.help-strip{background:#fff;border-radius:15px;padding:15px 18px;box-shadow:0 5px 18px rgba(0,0,0,.05);border-left:4px solid #ffc107}
</style></head><body class="hold-transition sidebar-mini"><div class="wrapper"><div class="content-wrapper">
<section class="content-header"><div class="container-fluid"><div class="report-hero"><div class="eyebrow">FLETEX · CENTRO DE INFORMES</div><h1>Informes específicos</h1><p>Consulta los registros del sistema en tablas y genera el informe detallado directamente desde la fila que quieras analizar.</p></div></div></section>
<section class="content"><div class="container-fluid">
<div class="d-flex flex-wrap justify-content-between align-items-center mb-4"><div class="nav-switch mb-2"><a href="informes_admin.jsp"><i class="fas fa-layer-group mr-1"></i> General</a><a href="informes_especificos_admin.jsp" class="active"><i class="fas fa-list-alt mr-1"></i> Específico</a></div><div class="help-strip"><i class="fas fa-info-circle mr-1 text-warning"></i><b>Selecciona un registro desde la tabla</b> y usa la última columna para generar su PDF.</div></div>
<%if(error!=null){%><div class="alert alert-danger">No se pudieron cargar los registros: <%=he(error)%></div><%}%>
<div class="card report-card">
 <div class="card-header"><div class="d-flex flex-wrap justify-content-between align-items-center"><div class="d-flex align-items-center"><div class="report-icon mr-3"><i class="fas fa-database"></i></div><div><h4 class="card-title mb-1">Registros disponibles</h4><div class="text-muted small">Vista general de registros con acceso al informe individual.</div></div></div><div class="search-box mt-2 mt-md-0"><i class="fas fa-search"></i><input id="buscarRegistro" class="form-control" type="text" placeholder="Buscar en la tabla..."></div></div></div>
 <div class="card-body">
  <ul class="nav record-tabs mb-4" role="tablist">
   <li class="nav-item"><a class="nav-link active" data-toggle="tab" href="#tabPedidos"><i class="fas fa-box mr-1"></i> Pedidos <span class="count-pill ml-1"><%=pedidosEsp.size()%></span></a></li>
   <li class="nav-item"><a class="nav-link" data-toggle="tab" href="#tabPagos"><i class="fas fa-coins mr-1"></i> Financiero / Pagos <span class="count-pill ml-1"><%=pagosEsp.size()%></span></a></li>
   <li class="nav-item"><a class="nav-link" data-toggle="tab" href="#tabFacturas"><i class="fas fa-file-invoice mr-1"></i> Facturas <span class="count-pill ml-1"><%=facturasEsp.size()%></span></a></li>
   <li class="nav-item"><a class="nav-link" data-toggle="tab" href="#tabActividad"><i class="fas fa-chart-line mr-1"></i> Actividad choferes <span class="count-pill ml-1"><%=choferes.size()%></span></a></li>
   <li class="nav-item"><a class="nav-link" data-toggle="tab" href="#tabUsuarios"><i class="fas fa-user mr-1"></i> Usuarios / Clientes <span class="count-pill ml-1"><%=usuarios.size()%></span></a></li>
   <li class="nav-item"><a class="nav-link" data-toggle="tab" href="#tabChoferes"><i class="fas fa-id-card-alt mr-1"></i> Choferes <span class="count-pill ml-1"><%=choferes.size()%></span></a></li>
   <li class="nav-item"><a class="nav-link" data-toggle="tab" href="#tabVehiculos"><i class="fas fa-truck mr-1"></i> Vehículos <span class="count-pill ml-1"><%=vehiculos.size()%></span></a></li>
  </ul>
  <div class="tab-content">
   <div class="tab-pane fade show active" id="tabPedidos"><div class="table-responsive"><table class="table table-hover table-bordered registro-table"><thead><tr><th>ID</th><th>Fecha</th><th>Cliente</th><th>Estado</th><th class="text-center">Informe específico</th></tr></thead><tbody><%if(pedidosEsp.isEmpty()){%><tr><td colspan="5" class="empty-row">No hay pedidos registrados.</td></tr><%}else{for(String[] x:pedidosEsp){%><tr><td><b>#<%=he(x[0])%></b></td><td><%=he(x[1])%></td><td><%=he(x[2])%></td><td><%=he(x[3])%></td><td class="text-center"><a target="_blank" class="btn btn-specific btn-sm" href="controlador/informe_admin.jsp?tipo=pedidos&desde=<%=x[4]%>&hasta=<%=x[4]%>&id_pedido=<%=x[0]%>"><i class="fas fa-file-pdf mr-1"></i> Ver informe</a></td></tr><%}}%></tbody></table></div></div>
   <div class="tab-pane fade" id="tabPagos"><div class="table-responsive"><table class="table table-hover table-bordered registro-table"><thead><tr><th>Pago</th><th>Pedido</th><th>Cliente</th><th>Estado</th><th>Monto</th><th class="text-center">Informe específico</th></tr></thead><tbody><%if(pagosEsp.isEmpty()){%><tr><td colspan="6" class="empty-row">No hay pagos registrados.</td></tr><%}else{for(String[] x:pagosEsp){%><tr><td><b>#<%=he(x[0])%></b></td><td>#<%=he(x[1])%></td><td><%=he(x[2])%></td><td><%=he(x[3])%></td><td>Gs. <%=he(x[4])%></td><td class="text-center"><a target="_blank" class="btn btn-specific btn-sm" href="controlador/informe_admin.jsp?tipo=financiero&desde=<%=x[5]%>&hasta=<%=x[5]%>&id_pago=<%=x[0]%>"><i class="fas fa-file-pdf mr-1"></i> Ver informe</a></td></tr><%}}%></tbody></table></div></div>

   <div class="tab-pane fade" id="tabFacturas"><div class="table-responsive"><table class="table table-hover table-bordered registro-table"><thead><tr><th>Factura</th><th>Fecha</th><th>Cliente</th><th>Estado</th><th>Total</th><th class="text-center">Informe específico</th></tr></thead><tbody><%if(facturasEsp.isEmpty()){%><tr><td colspan="6" class="empty-row">No hay facturas emitidas.</td></tr><%}else{for(String[] x:facturasEsp){%><tr><td><b><%=he(x[1])%></b></td><td><%=he(x[2])%></td><td><%=he(x[3])%></td><td><%=he(x[5])%></td><td>Gs. <%=he(x[4])%></td><td class="text-center"><a target="_blank" class="btn btn-specific btn-sm" href="controlador/informe_admin.jsp?tipo=facturas&desde=<%=x[6]%>&hasta=<%=x[6]%>&id_factura=<%=x[0]%>"><i class="fas fa-file-pdf mr-1"></i> Ver factura</a></td></tr><%}}%></tbody></table></div></div>
   <div class="tab-pane fade" id="tabActividad"><div class="table-responsive"><table class="table table-hover table-bordered registro-table"><thead><tr><th>ID</th><th>Chofer</th><th>Documento</th><th>Licencia</th><th class="text-center">Informe específico</th></tr></thead><tbody><%if(choferes.isEmpty()){%><tr><td colspan="5" class="empty-row">No hay choferes registrados.</td></tr><%}else{for(String[] x:choferes){%><tr><td><b>#<%=he(x[0])%></b></td><td><%=he(x[1])%></td><td><%=he(x[2])%></td><td><%=he(x[3])%></td><td class="text-center"><a target="_blank" class="btn btn-specific btn-sm" href="controlador/informe_admin.jsp?tipo=choferes&desde=2000-01-01&hasta=2100-12-31&chofer=<%=x[0]%>"><i class="fas fa-file-pdf mr-1"></i> Ver actividad</a></td></tr><%}}%></tbody></table></div></div>
   <div class="tab-pane fade" id="tabUsuarios"><div class="table-responsive"><table class="table table-hover table-bordered registro-table"><thead><tr><th style="width:75px">ID</th><th>Nombre y apellido</th><th>Documento</th><th>Correo electrónico</th><th class="text-center" style="width:190px">Informe específico</th></tr></thead><tbody>
   <%if(usuarios.isEmpty()){%><tr><td colspan="5" class="empty-row">No hay usuarios registrados.</td></tr><%}else{for(String[] x:usuarios){%><tr><td><b>#<%=he(x[0])%></b></td><td><%=he(x[1])%></td><td><span class="badge-doc"><%=he(x[2])%></span></td><td><%=he(x[3])%></td><td class="text-center"><a target="_blank" class="btn btn-specific btn-sm" href="controlador/reporte_admin.jsp?tipo=usuario_detalle&id=<%=x[0]%>"><i class="fas fa-file-pdf mr-1"></i> Ver informe</a></td></tr><%}}%>
   </tbody></table></div></div>
   <div class="tab-pane fade" id="tabChoferes"><div class="table-responsive"><table class="table table-hover table-bordered registro-table"><thead><tr><th style="width:75px">ID</th><th>Chofer</th><th>Documento</th><th>Licencia</th><th class="text-center" style="width:190px">Informe específico</th></tr></thead><tbody>
   <%if(choferes.isEmpty()){%><tr><td colspan="5" class="empty-row">No hay choferes registrados.</td></tr><%}else{for(String[] x:choferes){%><tr><td><b>#<%=he(x[0])%></b></td><td><%=he(x[1])%></td><td><span class="badge-doc"><%=he(x[2])%></span></td><td><%=he(x[3])%></td><td class="text-center"><a target="_blank" class="btn btn-specific btn-sm" href="controlador/reporte_admin.jsp?tipo=chofer_detalle&id=<%=x[0]%>"><i class="fas fa-file-pdf mr-1"></i> Ver informe</a></td></tr><%}}%>
   </tbody></table></div></div>
   <div class="tab-pane fade" id="tabVehiculos"><div class="table-responsive"><table class="table table-hover table-bordered registro-table"><thead><tr><th style="width:75px">ID</th><th>Vehículo</th><th>Chapa</th><th>Chofer / Propietario</th><th class="text-center" style="width:190px">Informe específico</th></tr></thead><tbody>
   <%if(vehiculos.isEmpty()){%><tr><td colspan="5" class="empty-row">No hay vehículos registrados.</td></tr><%}else{for(String[] x:vehiculos){%><tr><td><b>#<%=he(x[0])%></b></td><td><%=he(x[1])%></td><td><span class="badge-doc"><%=he(x[2])%></span></td><td><%=he(x[3])%></td><td class="text-center"><a target="_blank" class="btn btn-specific btn-sm" href="controlador/reporte_admin.jsp?tipo=vehiculo_detalle&id=<%=x[0]%>"><i class="fas fa-file-pdf mr-1"></i> Ver informe</a></td></tr><%}}%>
   </tbody></table></div></div>
  </div>
 </div>
</div>
</div></section></div><%@include file="footer.jsp"%></div>
<script>
(function(){
 var input=document.getElementById('buscarRegistro');
 function filtrar(){var q=(input.value||'').toLowerCase().trim();var active=document.querySelector('.tab-pane.active');if(!active)return;active.querySelectorAll('.registro-table tbody tr').forEach(function(tr){tr.style.display=tr.innerText.toLowerCase().indexOf(q)>=0?'':'none';});}
 input.addEventListener('input',filtrar);
 document.querySelectorAll('a[data-toggle="tab"]').forEach(function(a){a.addEventListener('shown.bs.tab',function(){document.querySelectorAll('.registro-table tbody tr').forEach(function(tr){tr.style.display='';});filtrar();});});
})();
</script></body></html>