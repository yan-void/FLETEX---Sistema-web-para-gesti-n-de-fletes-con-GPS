<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%!
String icH(String s){if(s==null)return "";return s.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;").replace("'","&#39;");}
%>
<%
HttpSession sc=request.getSession(false);
if(sc==null || !"1".equals(String.valueOf(sc.getAttribute("logueado")))){response.sendRedirect("index.jsp");return;}
boolean adminCliente=Boolean.TRUE.equals(sc.getAttribute("es_admin"));
String modoCliente=sc.getAttribute("modo_actual")!=null?String.valueOf(sc.getAttribute("modo_actual")):"CLIENTE";
if(adminCliente){response.sendRedirect("dashboard.jsp?acceso=solo_admin");return;}
if("CHOFER".equals(modoCliente)){response.sendRedirect("dashboard.jsp?acceso=modo_cliente");return;}
java.util.List<String[]> estadosCliente=new java.util.ArrayList<String[]>();
java.util.List<String[]> ciudadesCliente=new java.util.ArrayList<String[]>();
Connection cc=null;Statement stc=null;ResultSet rsc=null;
try{
 Class.forName("org.postgresql.Driver");cc=com.mycompany.fletex1.util.ConexionDB.getConnection();stc=cc.createStatement();
 rsc=stc.executeQuery("SELECT id_estado_pedido,nombre_estado FROM estados_pedido ORDER BY id_estado_pedido");while(rsc.next())estadosCliente.add(new String[]{rsc.getString(1),rsc.getString(2)});rsc.close();
 rsc=stc.executeQuery("SELECT id_ciudad,nombre_ciudad FROM ciudades ORDER BY nombre_ciudad");while(rsc.next())ciudadesCliente.add(new String[]{rsc.getString(1),rsc.getString(2)});
}catch(Exception e){request.setAttribute("errorInformesCliente",e.getMessage());}
finally{try{if(rsc!=null)rsc.close();}catch(Exception e){}try{if(stc!=null)stc.close();}catch(Exception e){}try{if(cc!=null)cc.close();}catch(Exception e){}}
%>
<!DOCTYPE html><html lang="es"><head><meta charset="UTF-8"><title>Mis informes - FLETEX</title><%@include file="header.jsp"%>
<style>
.client-report-card{border:0;border-radius:18px;box-shadow:0 10px 30px rgba(0,0,0,.08);overflow:hidden;background:#fff}.client-report-head{background:#191919;color:#fff;padding:20px 24px;border-left:5px solid #ffc107}.client-report-head i{color:#ffc107}.client-report-head p{color:#c9c9c9}.filter-label{font-size:.82rem;font-weight:700;color:#505050;letter-spacing:.01em}.filter-help{font-size:.8rem;color:#7a7a7a}.btn-fletex{background:#ffc107;border-color:#ffc107;color:#181818;font-weight:700;border-radius:9px;padding:.55rem 1.1rem}.btn-fletex:hover{background:#e0a800;border-color:#d39e00;color:#111}.form-control{border-radius:9px}.report-intro{background:#fff8df;border:1px solid #f5df91;border-radius:12px;padding:12px 16px;color:#665000;font-size:.88rem}.content-header h1{font-weight:600}
</style></head>
<body class="hold-transition sidebar-mini"><div class="wrapper"><div class="content-wrapper">
<section class="content-header"><div class="container-fluid"><h1>Mis informes</h1><p class="text-muted mb-0">Consulta tu actividad en FLETEX utilizando periodos y filtros personalizados.</p></div></section>
<section class="content"><div class="container-fluid">
<%if(request.getAttribute("errorInformesCliente")!=null){%><div class="alert alert-danger">No se pudieron cargar los filtros: <%=icH(String.valueOf(request.getAttribute("errorInformesCliente")))%></div><%}%>
<div class="report-intro mb-4"><i class="fas fa-info-circle mr-2"></i>Las fechas son obligatorias. Los demás filtros son opcionales y solo se aplican a tus propios pedidos y pagos.</div>

<div class="card client-report-card mb-4"><div class="client-report-head"><h4 class="mb-1"><i class="fas fa-box-open mr-2"></i>Mis pedidos</h4><p class="mb-0">Consulta tus solicitudes por periodo, estado y recorrido.</p></div>
<form method="get" target="_blank" action="controlador/informe_cliente.jsp"><input type="hidden" name="tipo" value="pedidos"><div class="card-body"><div class="row">
<div class="col-md-3"><label class="filter-label">Fecha desde *</label><input required type="date" name="desde" class="form-control"></div>
<div class="col-md-3"><label class="filter-label">Fecha hasta *</label><input required type="date" name="hasta" class="form-control"></div>
<div class="col-md-2"><label class="filter-label">Estado</label><select name="estado" class="form-control"><option value="">Todos</option><%for(String[] x:estadosCliente){%><option value="<%=x[0]%>"><%=icH(x[1])%></option><%}%></select></div>
<div class="col-md-2"><label class="filter-label">Ciudad origen</label><select name="origen" class="form-control"><option value="">Todas</option><%for(String[] x:ciudadesCliente){%><option value="<%=x[0]%>"><%=icH(x[1])%></option><%}%></select></div>
<div class="col-md-2"><label class="filter-label">Ciudad destino</label><select name="destino" class="form-control"><option value="">Todas</option><%for(String[] x:ciudadesCliente){%><option value="<%=x[0]%>"><%=icH(x[1])%></option><%}%></select></div>
</div></div><div class="card-footer d-flex justify-content-between align-items-center"><span class="filter-help"><i class="far fa-file-pdf mr-1"></i>Incluye cantidad de pedidos, pagados, cancelados y total pagado.</span><button class="btn btn-fletex"><i class="fas fa-file-pdf mr-1"></i> Generar informe</button></div></form></div>

<div class="card client-report-card mb-4"><div class="client-report-head"><h4 class="mb-1"><i class="fas fa-wallet mr-2"></i>Mis gastos y pagos</h4><p class="mb-0">Consulta tus transferencias, estados de pago, total confirmado e IVA incluido.</p></div>
<form method="get" target="_blank" action="controlador/informe_cliente.jsp"><input type="hidden" name="tipo" value="gastos"><div class="card-body"><div class="row">
<div class="col-md-4"><label class="filter-label">Fecha desde *</label><input required type="date" name="desde" class="form-control"></div>
<div class="col-md-4"><label class="filter-label">Fecha hasta *</label><input required type="date" name="hasta" class="form-control"></div>
<div class="col-md-4"><label class="filter-label">Estado del pago</label><select name="estado_pago" class="form-control"><option value="">Todos</option><option value="PENDIENTE">PENDIENTE</option><option value="EN_VERIFICACION">EN VERIFICACIÓN</option><option value="CONFIRMADO">CONFIRMADO</option><option value="RECHAZADO">RECHAZADO</option></select></div>
</div></div><div class="card-footer d-flex justify-content-between align-items-center"><span class="filter-help"><i class="fas fa-lock mr-1"></i>El cliente se toma automáticamente de tu sesión.</span><button class="btn btn-fletex"><i class="fas fa-file-pdf mr-1"></i> Generar informe</button></div></form></div>
</div></section></div><%@include file="footer.jsp"%></div></body></html>
