<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%!
String ichH(String s){if(s==null)return "";return s.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;").replace("'","&#39;");}
%>
<%
HttpSession sch=request.getSession(false);
if(sch==null || !"1".equals(String.valueOf(sch.getAttribute("logueado")))){response.sendRedirect("index.jsp");return;}
boolean adminChofer=Boolean.TRUE.equals(sch.getAttribute("es_admin"));
boolean esChofer=Boolean.TRUE.equals(sch.getAttribute("es_chofer"));
String modoChofer=sch.getAttribute("modo_actual")!=null?String.valueOf(sch.getAttribute("modo_actual")):"CLIENTE";
if(adminChofer){response.sendRedirect("dashboard.jsp?acceso=solo_admin");return;}
if(!esChofer || !"CHOFER".equals(modoChofer)){response.sendRedirect("dashboard.jsp?acceso=modo_chofer");return;}
Integer idChofer=null;try{idChofer=Integer.valueOf(String.valueOf(sch.getAttribute("id_usuario")));}catch(Exception e){try{idChofer=Integer.valueOf(String.valueOf(sch.getAttribute("id")));}catch(Exception x){}}
if(idChofer==null){response.sendRedirect("dashboard.jsp?acceso=denegado");return;}
java.util.List<String[]> estadosChofer=new java.util.ArrayList<String[]>();
java.util.List<String[]> ciudadesChofer=new java.util.ArrayList<String[]>();
java.util.List<String[]> vehiculosChofer=new java.util.ArrayList<String[]>();
Connection cch=null;PreparedStatement pch=null;Statement stch=null;ResultSet rch=null;
try{
 Class.forName("org.postgresql.Driver");cch=com.mycompany.fletex1.util.ConexionDB.getConnection();stch=cch.createStatement();
 rch=stch.executeQuery("SELECT id_estado_pedido,nombre_estado FROM estados_pedido ORDER BY id_estado_pedido");while(rch.next())estadosChofer.add(new String[]{rch.getString(1),rch.getString(2)});rch.close();
 rch=stch.executeQuery("SELECT id_ciudad,nombre_ciudad FROM ciudades ORDER BY nombre_ciudad");while(rch.next())ciudadesChofer.add(new String[]{rch.getString(1),rch.getString(2)});rch.close();
 pch=cch.prepareStatement("SELECT v.id_vehiculo, COALESCE(m.nombre_marca,'')||' '||COALESCE(md.nombre_modelo,'')||' - '||v.chapa AS etiqueta FROM vehiculos v JOIN marcas_vehiculo m ON m.id_marca=v.id_marca JOIN modelos_vehiculo md ON md.id_modelo=v.id_modelo WHERE v.id_chofer=? ORDER BY m.nombre_marca,md.nombre_modelo,v.chapa");pch.setInt(1,idChofer);rch=pch.executeQuery();while(rch.next())vehiculosChofer.add(new String[]{rch.getString(1),rch.getString(2)});
}catch(Exception e){request.setAttribute("errorInformesChofer",e.getMessage());}
finally{try{if(rch!=null)rch.close();}catch(Exception e){}try{if(pch!=null)pch.close();}catch(Exception e){}try{if(stch!=null)stch.close();}catch(Exception e){}try{if(cch!=null)cch.close();}catch(Exception e){}}
%>
<!DOCTYPE html><html lang="es"><head><meta charset="UTF-8"><title>Mis informes de chofer - FLETEX</title><%@include file="header.jsp"%>
<style>
.driver-report-card{border:0;border-radius:18px;box-shadow:0 10px 30px rgba(0,0,0,.08);overflow:hidden;background:#fff}.driver-report-head{background:#191919;color:#fff;padding:20px 24px;border-left:5px solid #ffc107}.driver-report-head i{color:#ffc107}.driver-report-head p{color:#c9c9c9}.filter-label{font-size:.82rem;font-weight:700;color:#505050;letter-spacing:.01em}.filter-help{font-size:.8rem;color:#7a7a7a}.btn-fletex{background:#ffc107;border-color:#ffc107;color:#181818;font-weight:700;border-radius:9px;padding:.55rem 1.1rem}.btn-fletex:hover{background:#e0a800;border-color:#d39e00;color:#111}.form-control{border-radius:9px}.report-intro{background:#fff8df;border:1px solid #f5df91;border-radius:12px;padding:12px 16px;color:#665000;font-size:.88rem}.content-header h1{font-weight:600}.mini-note{font-size:.78rem;color:#777;margin-top:5px}
</style></head>
<body class="hold-transition sidebar-mini"><div class="wrapper"><div class="content-wrapper">
<section class="content-header"><div class="container-fluid"><h1>Mis informes de chofer</h1><p class="text-muted mb-0">Consulta tus servicios y liquidaciones utilizando periodos y filtros personalizados.</p></div></section>
<section class="content"><div class="container-fluid">
<%if(request.getAttribute("errorInformesChofer")!=null){%><div class="alert alert-danger">No se pudieron cargar los filtros: <%=ichH(String.valueOf(request.getAttribute("errorInformesChofer")))%></div><%}%>
<div class="report-intro mb-4"><i class="fas fa-info-circle mr-2"></i>Las fechas son obligatorias. Los demás filtros son opcionales y los informes siempre se limitan al chofer que inició sesión.</div>

<div class="card driver-report-card mb-4"><div class="driver-report-head"><h4 class="mb-1"><i class="fas fa-route mr-2"></i>Mis servicios y envíos</h4><p class="mb-0">Consulta los pedidos que te fueron asignados por periodo, estado, vehículo y recorrido.</p></div>
<form method="get" target="_blank" action="controlador/informe_chofer.jsp"><input type="hidden" name="tipo" value="servicios"><div class="card-body">
<div class="row">
<div class="col-md-3"><label class="filter-label">Fecha desde *</label><input required type="date" name="desde" class="form-control"></div>
<div class="col-md-3"><label class="filter-label">Fecha hasta *</label><input required type="date" name="hasta" class="form-control"></div>
<div class="col-md-3"><label class="filter-label">Estado del pedido</label><select name="estado" class="form-control"><option value="">Todos</option><%for(String[] x:estadosChofer){%><option value="<%=x[0]%>"><%=ichH(x[1])%></option><%}%></select></div>
<div class="col-md-3"><label class="filter-label">Vehículo</label><select name="vehiculo" class="form-control"><option value="">Todos mis vehículos</option><%for(String[] x:vehiculosChofer){%><option value="<%=x[0]%>"><%=ichH(x[1])%></option><%}%></select></div>
</div>
<div class="row mt-3">
<div class="col-md-6"><label class="filter-label">Ciudad origen</label><select name="origen" class="form-control"><option value="">Todas</option><%for(String[] x:ciudadesChofer){%><option value="<%=x[0]%>"><%=ichH(x[1])%></option><%}%></select></div>
<div class="col-md-6"><label class="filter-label">Ciudad destino</label><select name="destino" class="form-control"><option value="">Todas</option><%for(String[] x:ciudadesChofer){%><option value="<%=x[0]%>"><%=ichH(x[1])%></option><%}%></select></div>
</div>
</div><div class="card-footer d-flex justify-content-between align-items-center"><span class="filter-help"><i class="far fa-file-pdf mr-1"></i>Incluye servicios encontrados, pagados, cancelados y valor de los servicios pagados.</span><button class="btn btn-fletex"><i class="fas fa-file-pdf mr-1"></i> Generar informe</button></div></form></div>

<div class="card driver-report-card mb-4"><div class="driver-report-head"><h4 class="mb-1"><i class="fas fa-hand-holding-usd mr-2"></i>Mis liquidaciones</h4><p class="mb-0">Consulta cuánto te corresponde por tus servicios y qué montos FLETEX ya te pagó.</p></div>
<form method="get" target="_blank" action="controlador/informe_chofer.jsp"><input type="hidden" name="tipo" value="liquidaciones"><div class="card-body"><div class="row">
<div class="col-md-3"><label class="filter-label">Fecha desde *</label><input required type="date" name="desde" class="form-control"><div class="mini-note">Se toma la fecha del servicio.</div></div>
<div class="col-md-3"><label class="filter-label">Fecha hasta *</label><input required type="date" name="hasta" class="form-control"><div class="mini-note">Se toma la fecha del servicio.</div></div>
<div class="col-md-3"><label class="filter-label">Estado de liquidación</label><select name="estado_liquidacion" class="form-control"><option value="">Todas</option><option value="PENDIENTE">PENDIENTE</option><option value="PAGADA">PAGADA</option><option value="ANULADA">ANULADA</option></select></div>
<div class="col-md-3"><label class="filter-label">Vehículo</label><select name="vehiculo" class="form-control"><option value="">Todos mis vehículos</option><%for(String[] x:vehiculosChofer){%><option value="<%=x[0]%>"><%=ichH(x[1])%></option><%}%></select></div>
</div></div><div class="card-footer d-flex justify-content-between align-items-center"><span class="filter-help"><i class="fas fa-lock mr-1"></i>El chofer se obtiene automáticamente de tu sesión; no puedes consultar liquidaciones de otra persona.</span><button class="btn btn-fletex"><i class="fas fa-file-pdf mr-1"></i> Generar informe</button></div></form></div>
</div></section></div><%@include file="footer.jsp"%></div></body></html>
