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
<%! private String hh(String v){return v==null?"":v.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;");} %>
<%
String numeroDocActual="";
Connection cc=null;PreparedStatement cp=null;ResultSet cr=null;
try{Integer idu=Integer.valueOf(String.valueOf(sesion.getAttribute("id_usuario")!=null?sesion.getAttribute("id_usuario"):sesion.getAttribute("id")));Class.forName("org.postgresql.Driver");cc=com.mycompany.fletex1.util.ConexionDB.getConnection();cp=cc.prepareStatement("SELECT documento FROM usuarios WHERE id_usuario=?");cp.setInt(1,idu);cr=cp.executeQuery();if(cr.next())numeroDocActual=cr.getString("documento");}catch(Exception ignore){}finally{try{if(cr!=null)cr.close();}catch(Exception e){}try{if(cp!=null)cp.close();}catch(Exception e){}try{if(cc!=null)cc.close();}catch(Exception e){}}
%>
<div class="content-wrapper">
  <div class="content-header"><div class="container-fluid"><h1><i class="fas fa-id-card-alt" style="color:#D49A2A"></i> Convertirse en chofer</h1></div></div>
  <div class="content"><div class="container-fluid"><div class="row justify-content-center"><div class="col-lg-7">
    <div class="card card-warning card-outline">
      <div class="card-header"><h3 class="card-title">Completa tus datos de chofer</h3></div>
      <form id="formChofer">
        <div class="card-body">
          <div class="alert alert-light border"><i class="fas fa-info-circle mr-2"></i>Tu nombre, correo y teléfono ya pertenecen a tu cuenta. Solo necesitamos los datos específicos para habilitarte como chofer.</div>
          <div class="form-group"><label>Documento registrado</label><input type="text" class="form-control" value="<%=hh(numeroDocActual)%>" readonly></div>
          <% if(numeroDocActual==null||numeroDocActual.trim().isEmpty()){ %><div class="alert alert-warning"><i class="fas fa-exclamation-triangle mr-1"></i>Antes de convertirte en chofer debes registrar tu documento (RUC o cédula de identidad) en <a href="perfil.jsp"><strong>Mi perfil</strong></a>.</div><% } %>
          <div class="form-group"><label>Número de licencia <span class="text-danger">*</span></label><input type="text" class="form-control" name="licencia" id="licencia" maxlength="50" required></div>
          <div id="mensajeChofer"></div>
        </div>
        <div class="card-footer text-right"><a href="dashboard.jsp" class="btn btn-secondary">Cancelar</a> <button type="submit" class="btn btn-warning" <%=((numeroDocActual==null||numeroDocActual.trim().isEmpty())?"disabled":"")%>><i class="fas fa-check mr-1"></i> Convertirme en chofer</button></div>
      </form>
    </div>
  </div></div></div></div>
</div>
<script>
$('#formChofer').on('submit', function(e){
  e.preventDefault();
  $('#mensajeChofer').html('<div class="text-muted"><i class="fas fa-spinner fa-spin"></i> Procesando...</div>');
  $.ajax({type:'POST', url:'controlador/convertirse_chofer.jsp', data:$(this).serialize(), dataType:'json'})
   .done(function(r){
      if(r.ok){ $('#mensajeChofer').html('<div class="alert alert-success">'+r.mensaje+'</div>'); setTimeout(function(){ window.location='dashboard.jsp'; },900); }
      else $('#mensajeChofer').html('<div class="alert alert-danger">'+r.mensaje+'</div>');
   }).fail(function(){ $('#mensajeChofer').html('<div class="alert alert-danger">No se pudo completar el registro.</div>'); });
});
</script>
<%@include file="footer.jsp"%>
