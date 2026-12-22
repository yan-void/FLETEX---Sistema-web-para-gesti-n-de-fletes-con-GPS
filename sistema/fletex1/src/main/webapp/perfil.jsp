<%@page pageEncoding="UTF-8"%>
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
private String h(String v){ if(v==null)return ""; return v.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;").replace("'","&#39;"); }
%>
<%
Integer perfilId = null;
Object perfilIdObj = sesion.getAttribute("id_usuario");
if (perfilIdObj != null) try { perfilId = Integer.valueOf(perfilIdObj.toString()); } catch(Exception ignore) {}
if (perfilId == null) { response.sendRedirect("index.jsp"); return; }

String pNombre="", pApellido="", pEmail="", pTelefono="", pLicencia="", pDocumento="";
String pBanco="", pNumeroCuenta="", pTitularCuenta="";
double pPuntuacion=0; boolean pDisponible=false; int pCantCalif=0, pCantVehiculos=0;
Connection pc=null; PreparedStatement pp=null; ResultSet pr=null;
try {
 Class.forName("org.postgresql.Driver");
 pc=com.mycompany.fletex1.util.ConexionDB.getConnection();
 pp=pc.prepareStatement("SELECT u.nombre,u.apellido,u.email,u.telefono,u.documento,COALESCE(u.puntuacion,0) puntuacion,c.licencia,COALESCE(c.disponible,false) disponible FROM usuarios u LEFT JOIN choferes c ON c.id_chofer=u.id_usuario WHERE u.id_usuario=?");
 pp.setInt(1,perfilId); pr=pp.executeQuery();
 if(pr.next()){pNombre=pr.getString("nombre");pApellido=pr.getString("apellido");pEmail=pr.getString("email");pTelefono=pr.getString("telefono");pDocumento=pr.getString("documento");pPuntuacion=pr.getDouble("puntuacion");pLicencia=pr.getString("licencia");pDisponible=pr.getBoolean("disponible");}
 pr.close();pp.close();
 pp=pc.prepareStatement("SELECT COUNT(*) FROM calificaciones WHERE calificado_id=?"); pp.setInt(1,perfilId);pr=pp.executeQuery();if(pr.next())pCantCalif=pr.getInt(1);pr.close();pp.close();
 if(rolEsChofer){
   pp=pc.prepareStatement("SELECT COUNT(*) FROM vehiculos WHERE id_chofer=?");pp.setInt(1,perfilId);pr=pp.executeQuery();if(pr.next())pCantVehiculos=pr.getInt(1);pr.close();pp.close();
   pp=pc.prepareStatement("SELECT banco,numero_cuenta,titular FROM cuentas_bancarias_chofer WHERE id_chofer=?");pp.setInt(1,perfilId);pr=pp.executeQuery();
   if(pr.next()){pBanco=pr.getString("banco");pNumeroCuenta=pr.getString("numero_cuenta");pTitularCuenta=pr.getString("titular");}
 }
} catch(Exception e) { request.setAttribute("perfilErrorBD", e.getMessage()); }
finally{try{if(pr!=null)pr.close();}catch(Exception x){}try{if(pp!=null)pp.close();}catch(Exception x){}try{if(pc!=null)pc.close();}catch(Exception x){}}
String flash=(String)sesion.getAttribute("perfil_mensaje"); String flashTipo=(String)sesion.getAttribute("perfil_tipo"); sesion.removeAttribute("perfil_mensaje");sesion.removeAttribute("perfil_tipo");
String iniciales=((pNombre!=null&&!pNombre.isEmpty()?pNombre.substring(0,1):"")+(pApellido!=null&&!pApellido.isEmpty()?pApellido.substring(0,1):"")).toUpperCase();
String pNumeroDocumento=pDocumento==null?"":pDocumento;
%>
<link rel="stylesheet" href="css/profile-shipments.css">
<div class="content-wrapper"><div class="content pt-4"><div class="container-fluid">
  <div class="fx-profile-hero">
    <div class="d-flex align-items-center flex-wrap">
      <div class="fx-avatar mr-4" style="background:#fff;padding:8px;overflow:hidden"><img src="dist/img/fletex/fletex-isotipo.png" alt="FLETEX" style="width:100%;height:100%;object-fit:contain"></div>
      <div class="flex-grow-1 mt-2 mt-md-0"><div class="small text-uppercase" style="letter-spacing:.08em;color:rgba(255,255,255,.6);font-weight:800">Mi perfil Fletex</div><h2 class="mb-1 font-weight-bold"><%=h(pNombre)%> <%=h(pApellido)%></h2><div style="color:rgba(255,255,255,.7)"><i class="far fa-envelope mr-1"></i><%=h(pEmail)%></div></div>
      <a href="dashboard.jsp" class="btn btn-outline-light mt-3 mt-md-0"><i class="fas fa-arrow-left mr-1"></i> Volver al inicio</a>
    </div>
    <div class="fx-profile-meta">
      <div class="fx-profile-chip"><small>Tipo de cuenta</small><strong><%=rolEsAdmin?"Administrador":(rolEsChofer?"Cliente + Chofer":"Cliente")%></strong></div>
      <div class="fx-profile-chip"><small>Puntuación</small><strong><i class="fas fa-star" style="color:#f2a51a"></i> <%=String.format(java.util.Locale.US,"%.1f",pPuntuacion)%> (<%=pCantCalif%>)</strong></div>
      <% if(rolEsChofer){ %><div class="fx-profile-chip"><small>Vehículos</small><strong><%=pCantVehiculos%> registrados</strong></div><div class="fx-profile-chip"><small>Disponibilidad</small><strong><%=pDisponible?"Disponible":"No disponible"%></strong></div><% } %>
    </div>
  </div>
  <% if(flash!=null){ %><div class="alert <%= "ok".equals(flashTipo)?"alert-success":"alert-danger" %> alert-dismissible fade show"><%=h(flash)%><button type="button" class="close" data-dismiss="alert">&times;</button></div><% } %>
  <% if(request.getAttribute("perfilErrorBD")!=null){ %><div class="alert alert-danger">No se pudo cargar el perfil: <%=h(String.valueOf(request.getAttribute("perfilErrorBD")))%></div><% } %>
  <form action="controlador/perfil.jsp" method="post" id="formPerfil">
    <div class="row">
      <div class="col-lg-7 mb-4"><div class="fx-profile-card"><h3><i class="fas fa-user-edit"></i>Datos personales</h3><div class="row">
        <div class="col-md-6 form-group"><label>Nombre</label><input name="nombre" class="form-control" value="<%=h(pNombre)%>" maxlength="80" required></div>
        <div class="col-md-6 form-group"><label>Apellido</label><input name="apellido" class="form-control" value="<%=h(pApellido)%>" maxlength="80" required></div>
        <div class="col-md-6 form-group"><label>Correo electrónico</label><input type="email" name="email" class="form-control" value="<%=h(pEmail)%>" maxlength="120" required></div>
        <div class="col-md-6 form-group"><label>Teléfono</label><input name="telefono" class="form-control" value="<%=h(pTelefono)%>" maxlength="30" required></div>
        <div class="col-md-6 form-group"><label>Documento <% if(!rolEsAdmin){ %><span class="text-danger">*</span><% } %></label><input name="documento" id="documentoPerfil" class="form-control" value="<%=h(pNumeroDocumento)%>" maxlength="20" <%=!rolEsAdmin?"required":""%> placeholder="RUC o cédula de identidad"></div>
      </div><div class="text-muted small"><i class="fas fa-info-circle mr-1"></i>Ingresa tu RUC o, si no dispones de uno, tu cédula de identidad.</div></div></div>
      <div class="col-lg-5 mb-4"><div class="fx-profile-card"><h3><i class="fas fa-key"></i>Cambiar contraseña</h3><div class="form-group"><label>Contraseña actual</label><input type="password" name="password_actual" class="form-control" autocomplete="current-password"></div><div class="form-group"><label>Nueva contraseña</label><input type="password" id="passwordNueva" name="password_nueva" class="form-control" minlength="4" autocomplete="new-password"></div><div class="form-group"><label>Repetir nueva contraseña</label><input type="password" id="passwordRepetir" name="password_repetir" class="form-control" minlength="4" autocomplete="new-password"></div><div class="text-muted small">Déjalos vacíos si no quieres cambiar tu contraseña.</div></div></div>
      <% if(rolEsChofer){ %>
      <div class="col-12 mb-4"><div class="fx-profile-card"><h3><i class="fas fa-id-card-alt"></i>Datos de chofer</h3><div class="row"><div class="col-md-8 form-group"><label>Licencia</label><input name="licencia" class="form-control" value="<%=h(pLicencia)%>" required></div><div class="col-md-4 form-group"><label>Estado</label><div class="custom-control custom-switch mt-2"><input type="checkbox" class="custom-control-input" id="disponible" name="disponible" value="1" <%=pDisponible?"checked":""%>><label class="custom-control-label" for="disponible">Disponible</label></div></div></div></div></div>
      <div class="col-12 mb-4"><div class="fx-profile-card"><h3><i class="fas fa-university"></i>Datos bancarios para liquidaciones</h3>
        <div class="alert alert-light border mb-3"><i class="fas fa-info-circle mr-1 text-warning"></i>Estos datos serán visibles para el administrador cuando FLETEX tenga que transferirte una liquidación. No ingreses contraseñas, PIN ni códigos de seguridad.</div>
        <div class="row">
          <div class="col-md-4 form-group"><label>Banco</label><input name="banco_chofer" class="form-control" value="<%=h(pBanco)%>" maxlength="100" placeholder="Ej.: Banco ..."></div>
          <div class="col-md-4 form-group"><label>Número de cuenta</label><input name="numero_cuenta_chofer" class="form-control" value="<%=h(pNumeroCuenta)%>" maxlength="100" placeholder="Número de cuenta"></div>
          <div class="col-md-4 form-group"><label>Titular</label><input name="titular_cuenta_chofer" class="form-control" value="<%=h(pTitularCuenta)%>" maxlength="150" placeholder="Nombre del titular"></div>
        </div>
        <div class="text-muted small">Puedes dejar los tres campos vacíos y registrarlos más adelante. Si completas uno, debes completar los tres.</div>
      </div></div>
      <% } %>
    </div>
    <div class="text-right mb-4"><button class="btn fx-save-btn" type="submit"><i class="fas fa-save mr-1"></i> Guardar cambios</button></div>
  </form>
</div></div></div>
<script>$('#formPerfil').on('submit',function(e){var a=$('#passwordNueva').val(),b=$('#passwordRepetir').val();if(a!==b){e.preventDefault();alert('Las nuevas contraseñas no coinciden.');}});</script>
<%@include file="footer.jsp"%>
