<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@include file="header.jsp"%>
<%
// Verifica la sesión antes de procesar contenido protegido.
if (request.getSession(false) == null || !"1".equals(String.valueOf(request.getSession(false).getAttribute("logueado")))) {
    response.sendRedirect("index.jsp");
    return;
}
%>
<%!
private String hf(String v){if(v==null)return "";return v.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;").replace("'","&#39;");}
%>
<%
String fiscalMsg=(String)sesion.getAttribute("fiscal_mensaje"), fiscalTipo=(String)sesion.getAttribute("fiscal_tipo");
sesion.removeAttribute("fiscal_mensaje");sesion.removeAttribute("fiscal_tipo");
int idDatos=0;String razon="",fantasia="",rucEmpresa="",actividad="",direccion="",ciudad="",telefonoEmpresa="",correoEmpresa="";
Connection fc=null;PreparedStatement fps=null;ResultSet frs=null;
try{
 Class.forName("org.postgresql.Driver");fc=com.mycompany.fletex1.util.ConexionDB.getConnection();
 fps=fc.prepareStatement("SELECT id_datos_fiscales,razon_social,nombre_fantasia,ruc,actividad_economica,direccion,ciudad,telefono,correo FROM datos_fiscales_fletex WHERE activo=true ORDER BY id_datos_fiscales DESC LIMIT 1");
 frs=fps.executeQuery();if(frs.next()){idDatos=frs.getInt("id_datos_fiscales");razon=frs.getString("razon_social");fantasia=frs.getString("nombre_fantasia");rucEmpresa=frs.getString("ruc");actividad=frs.getString("actividad_economica");direccion=frs.getString("direccion");ciudad=frs.getString("ciudad");telefonoEmpresa=frs.getString("telefono");correoEmpresa=frs.getString("correo");}
 frs.close();fps.close();frs=null;fps=null;
}catch(Exception e){request.setAttribute("fiscal_error",e.getMessage());}
%>
<link rel="stylesheet" href="css/profile-shipments.css">
<style>
.fx-fiscal-hero{background:linear-gradient(135deg,#1f2327,#30363c);color:#fff;border-radius:18px;padding:24px 28px;margin-bottom:22px;box-shadow:0 12px 28px rgba(0,0,0,.13)}
.fx-fiscal-card{border:0;border-radius:16px;box-shadow:0 8px 24px rgba(0,0,0,.08);overflow:hidden}.fx-fiscal-card .card-header{background:#1f2327;color:#fff;border:0}.fx-fiscal-card .card-title i{color:#ffc107}.fiscal-label{font-weight:700;color:#343a40}.table td,.table th{vertical-align:middle}.badge-vigente{background:#28a745;color:#fff}.badge-vencido{background:#dc3545;color:#fff}.badge-futuro{background:#17a2b8;color:#fff}.num{font-family:Consolas,monospace;font-weight:700}
</style>
<div class="content-wrapper"><div class="content pt-4"><div class="container-fluid">
  <div class="fx-fiscal-hero d-flex justify-content-between align-items-center flex-wrap">
    <div><div class="small text-uppercase" style="letter-spacing:.08em;color:#ffc107;font-weight:800">Facturación</div><h2 class="mb-1 font-weight-bold">Configuración fiscal</h2><div style="color:rgba(255,255,255,.7)">Datos de FLETEX y timbrados utilizados para emitir facturas.</div></div>
    <i class="fas fa-file-invoice-dollar fa-3x" style="color:#ffc107"></i>
  </div>
  <% if(fiscalMsg!=null){ %><div class="alert <%= "ok".equals(fiscalTipo)?"alert-success":"alert-danger" %> alert-dismissible fade show"><%=hf(fiscalMsg)%><button type="button" class="close" data-dismiss="alert">&times;</button></div><% } %>
  <% if(request.getAttribute("fiscal_error")!=null){ %><div class="alert alert-danger">No se pudo cargar la configuración fiscal: <%=hf(String.valueOf(request.getAttribute("fiscal_error")))%></div><% } %>

  <div class="card fx-fiscal-card mb-4"><div class="card-header"><h3 class="card-title"><i class="fas fa-building mr-2"></i>Datos fiscales de FLETEX</h3></div><div class="card-body">
    <form method="post" action="controlador/configuracion_fiscal.jsp">
      <input type="hidden" name="tipo" value="guardar_datos"><input type="hidden" name="id_datos" value="<%=idDatos%>">
      <div class="row">
        <div class="col-md-6 form-group"><label class="fiscal-label">Razón social *</label><input class="form-control" name="razon_social" maxlength="150" required value="<%=hf(razon)%>"></div>
        <div class="col-md-6 form-group"><label class="fiscal-label">Nombre de fantasía</label><input class="form-control" name="nombre_fantasia" maxlength="150" value="<%=hf(fantasia)%>" placeholder="FLETEX"></div>
        <div class="col-md-4 form-group"><label class="fiscal-label">RUC de FLETEX *</label><input class="form-control" name="ruc" maxlength="20" required value="<%=hf(rucEmpresa)%>" placeholder="Ej.: 80000000-0"></div>
        <div class="col-md-8 form-group"><label class="fiscal-label">Actividad económica</label><input class="form-control" name="actividad_economica" maxlength="200" value="<%=hf(actividad)%>" placeholder="Servicios de transporte y fletes"></div>
        <div class="col-md-7 form-group"><label class="fiscal-label">Dirección</label><input class="form-control" name="direccion" maxlength="200" value="<%=hf(direccion)%>"></div>
        <div class="col-md-5 form-group"><label class="fiscal-label">Ciudad</label><input class="form-control" name="ciudad" maxlength="100" value="<%=hf(ciudad)%>"></div>
        <div class="col-md-6 form-group"><label class="fiscal-label">Teléfono</label><input class="form-control" name="telefono" maxlength="50" value="<%=hf(telefonoEmpresa)%>"></div>
        <div class="col-md-6 form-group"><label class="fiscal-label">Correo</label><input type="email" class="form-control" name="correo" maxlength="150" value="<%=hf(correoEmpresa)%>"></div>
      </div>
      <div class="text-right"><button class="btn btn-warning font-weight-bold"><i class="fas fa-save mr-1"></i> Guardar datos fiscales</button></div>
    </form>
  </div></div>

  <div class="card fx-fiscal-card mb-4"><div class="card-header"><h3 class="card-title"><i class="fas fa-stamp mr-2"></i>Registrar timbrado</h3></div><div class="card-body">
    <div class="alert alert-light border"><i class="fas fa-info-circle text-warning mr-1"></i> El número actual se inicia automáticamente en <strong>número inicial - 1</strong>. La numeración avanzará cuando conectemos la emisión automática de facturas.</div>
    <form method="post" action="controlador/configuracion_fiscal.jsp" id="formTimbrado">
      <input type="hidden" name="tipo" value="crear_timbrado">
      <div class="row">
        <div class="col-md-4 form-group"><label class="fiscal-label">N.º de timbrado *</label><input class="form-control" name="numero_timbrado" maxlength="20" required></div>
        <div class="col-md-4 form-group"><label class="fiscal-label">Inicio de vigencia *</label><input type="date" class="form-control" name="fecha_inicio" required></div>
        <div class="col-md-4 form-group"><label class="fiscal-label">Fin de vigencia *</label><input type="date" class="form-control" name="fecha_fin" required></div>
        <div class="col-md-3 form-group"><label class="fiscal-label">Establecimiento *</label><input class="form-control" name="establecimiento" maxlength="3" pattern="[0-9]{3}" value="001" required></div>
        <div class="col-md-3 form-group"><label class="fiscal-label">Punto expedición *</label><input class="form-control" name="punto_expedicion" maxlength="3" pattern="[0-9]{3}" value="001" required></div>
        <div class="col-md-2 form-group"><label class="fiscal-label">N.º inicial *</label><input type="number" min="1" class="form-control" name="numero_inicial" value="1" required></div>
        <div class="col-md-2 form-group"><label class="fiscal-label">N.º final</label><input type="number" min="1" class="form-control" name="numero_final" placeholder="Opcional"></div>
        <div class="col-md-2 form-group"><label class="fiscal-label">Estado</label><div class="custom-control custom-switch mt-2"><input type="checkbox" class="custom-control-input" id="activoNuevo" name="activo" value="1"><label class="custom-control-label" for="activoNuevo">Activar</label></div></div>
      </div>
      <div class="text-right"><button class="btn btn-warning font-weight-bold"><i class="fas fa-plus mr-1"></i> Registrar timbrado</button></div>
    </form>
  </div></div>

  <div class="card fx-fiscal-card mb-4"><div class="card-header"><h3 class="card-title"><i class="fas fa-list mr-2"></i>Timbrados registrados</h3></div><div class="card-body"><div class="table-responsive"><table class="table table-hover table-bordered"><thead><tr><th>Timbrado</th><th>Vigencia</th><th>Est./Punto</th><th>Numeración</th><th>Actual</th><th>Estado</th><th>Acción</th></tr></thead><tbody>
<%
boolean hayTim=false;
try{
 if(fc==null||fc.isClosed()){Class.forName("org.postgresql.Driver");fc=com.mycompany.fletex1.util.ConexionDB.getConnection();}
 fps=fc.prepareStatement("SELECT id_timbrado,numero_timbrado,fecha_inicio,fecha_fin,establecimiento,punto_expedicion,numero_inicial,numero_actual,numero_final,activo,CASE WHEN CURRENT_DATE<fecha_inicio THEN 'FUTURO' WHEN CURRENT_DATE>fecha_fin THEN 'VENCIDO' ELSE 'VIGENTE' END AS vigencia FROM timbrados ORDER BY activo DESC,fecha_fin DESC,id_timbrado DESC");frs=fps.executeQuery();
 while(frs.next()){hayTim=true;String vig=frs.getString("vigencia");boolean act=frs.getBoolean("activo");Integer nf=(Integer)frs.getObject("numero_final");%>
 <tr><td class="num"><%=hf(frs.getString("numero_timbrado"))%></td><td><%=frs.getDate("fecha_inicio")%><br><small>al <%=frs.getDate("fecha_fin")%></small></td><td class="num"><%=hf(frs.getString("establecimiento"))%>-<%=hf(frs.getString("punto_expedicion"))%></td><td><%=frs.getInt("numero_inicial")%> - <%=nf==null?"Sin límite":nf%></td><td class="num"><%=frs.getInt("numero_actual")%></td><td><span class="badge badge-<%=vig.toLowerCase()%>"><%=vig%></span><br><span class="badge <%=act?"badge-success":"badge-secondary"%> mt-1"><%=act?"ACTIVO":"INACTIVO"%></span></td><td>
 <% if(!act){ %><form method="post" action="controlador/configuracion_fiscal.jsp" class="d-inline" onsubmit="return fletexConfirmForm(this,'¿Activar este timbrado? Los demás timbrados quedarán inactivos.');"><input type="hidden" name="tipo" value="activar_timbrado"><input type="hidden" name="id_timbrado" value="<%=frs.getInt("id_timbrado")%>"><button class="btn btn-sm btn-success"><i class="fas fa-check"></i> Activar</button></form><% } else { %><form method="post" action="controlador/configuracion_fiscal.jsp" class="d-inline" onsubmit="return fletexConfirmForm(this,'¿Desactivar el timbrado activo? No se podrán emitir nuevas facturas hasta activar otro.');"><input type="hidden" name="tipo" value="desactivar_timbrado"><input type="hidden" name="id_timbrado" value="<%=frs.getInt("id_timbrado")%>"><button class="btn btn-sm btn-outline-danger"><i class="fas fa-ban"></i> Desactivar</button></form><% } %>
 </td></tr>
 <% }
}catch(Exception e){%><tr><td colspan="7" class="text-danger">No se pudieron cargar los timbrados: <%=hf(e.getMessage())%></td></tr><%}
finally{try{if(frs!=null)frs.close();}catch(Exception e){}try{if(fps!=null)fps.close();}catch(Exception e){}try{if(fc!=null)fc.close();}catch(Exception e){}}
if(!hayTim){%><tr><td colspan="7" class="text-center text-muted py-4">Todavía no hay timbrados registrados.</td></tr><%}%>
</tbody></table></div></div></div>
</div></div></div>
<%@include file="footer.jsp"%>
