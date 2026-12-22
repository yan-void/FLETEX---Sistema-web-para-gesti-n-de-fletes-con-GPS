<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@include file="header.jsp"%>
<%
// Verifica la sesión antes de procesar contenido protegido.
if (request.getSession(false) == null || !"1".equals(String.valueOf(request.getSession(false).getAttribute("logueado")))) {
    response.sendRedirect("index.jsp");
    return;
}
%>
<div class="content-wrapper">
 <div class="content-header"><div class="container-fluid"><h1><i class="fas fa-truck" style="color:#D49A2A"></i> Agregar vehículo</h1></div></div>
 <div class="content"><div class="container-fluid"><div class="row">
  <div class="col-lg-7">
   <div class="card card-warning card-outline"><div class="card-header"><h3 class="card-title">Datos del vehículo</h3></div>
    <form id="formVehiculo"><div class="card-body">
      <div class="row">
       <div class="col-md-6"><div class="form-group"><label>Marca *</label><select class="form-control" id="id_marca" name="id_marca" required><option value="">Seleccione...</option></select></div></div>
       <div class="col-md-6"><div class="form-group"><label>Modelo *</label><select class="form-control" id="id_modelo" name="id_modelo" required><option value="">Seleccione marca primero</option></select></div></div>
       <div class="col-md-6"><div class="form-group"><label>Color *</label><select class="form-control" id="id_color" name="id_color" required><option value="">Seleccione...</option></select></div></div>
       <div class="col-md-6"><div class="form-group"><label>Tipo de vehículo *</label><select class="form-control" id="id_tipo_vehiculo" name="id_tipo_vehiculo" required><option value="">Seleccione...</option></select></div></div>
       <div class="col-md-6"><div class="form-group"><label>Chapa *</label><input class="form-control" name="chapa" required maxlength="30"></div></div>
       <div class="col-md-6"><div class="form-group"><label>Cédula verde *</label><input class="form-control" name="cedula_verde" required maxlength="50"></div></div>
       <div class="col-md-6"><div class="form-group"><label>Capacidad de carga (kg) *</label><input type="number" min="1" step="0.01" class="form-control" name="capacidad_carga" required></div></div>
       <div class="col-12"><div class="form-group mb-1"><label><i class="fas fa-boxes" style="color:#D49A2A"></i> Tipos de carga que puede transportar *</label><p class="text-muted small mb-2">Selecciona todos los tipos de carga para los que este vehículo está preparado. Esto determinará qué solicitudes podrá recibir.</p><div id="tiposCargaVehiculo" class="row"></div></div></div>
      </div><div id="mensajeVehiculo"></div>
    </div><div class="card-footer text-right"><button class="btn btn-warning" type="submit"><i class="fas fa-save mr-1"></i> Guardar vehículo</button></div></form>
   </div>
  </div>
  <div class="col-lg-5"><div class="card card-secondary card-outline"><div class="card-header"><h3 class="card-title">Mis vehículos</h3></div><div class="card-body" id="misVehiculos"><span class="text-muted">Cargando...</span></div></div></div>
 </div></div></div>
</div>
<div class="modal fade" id="modalCargas" tabindex="-1"><div class="modal-dialog"><div class="modal-content"><div class="modal-header"><h5 class="modal-title"><i class="fas fa-boxes mr-2" style="color:#D49A2A"></i>Tipos de carga del vehículo</h5><button type="button" class="close" data-dismiss="modal">&times;</button></div><div class="modal-body"><input type="hidden" id="vehiculoCargasId"><p class="text-muted small">Marca todos los tipos de carga que este vehículo puede transportar.</p><div id="editarTiposCarga" class="row"></div><div id="mensajeCargas"></div></div><div class="modal-footer"><button type="button" class="btn btn-secondary" data-dismiss="modal">Cancelar</button><button type="button" class="btn btn-warning" onclick="guardarCargasVehiculo()"><i class="fas fa-save mr-1"></i>Guardar capacidades</button></div></div></div></div>
<script>
var catalogoCargas=[];
function cargarCatalogos(){
 $.getJSON('controlador/agregar_vehiculo.jsp?tipo=catalogos', function(r){
   if(!r.ok) return;
   r.marcas.forEach(x=>$('#id_marca').append('<option value="'+x.id+'">'+x.nombre+'</option>'));
   r.colores.forEach(x=>$('#id_color').append('<option value="'+x.id+'">'+x.nombre+'</option>'));
   r.tipos.forEach(x=>$('#id_tipo_vehiculo').append('<option value="'+x.id+'">'+x.nombre+'</option>'));
   catalogoCargas=r.cargas||[]; var hc=''; r.cargas.forEach(x=>{hc+='<div class="col-md-6 mb-2"><label class="border rounded p-2 w-100 mb-0" style="cursor:pointer;background:#fafafa"><input type="checkbox" name="tipos_carga" value="'+x.id+'" class="mr-2">'+x.nombre+'</label></div>';}); $('#tiposCargaVehiculo').html(hc);
 });
}
$('#id_marca').on('change',function(){
 $('#id_modelo').html('<option value="">Seleccione...</option>');
 if(!this.value) return;
 $.getJSON('controlador/agregar_vehiculo.jsp?tipo=modelos&id_marca='+encodeURIComponent(this.value), function(r){ if(r.ok) r.modelos.forEach(x=>$('#id_modelo').append('<option value="'+x.id+'">'+x.nombre+'</option>')); });
});
function cargarMisVehiculos(){
 $.getJSON('controlador/agregar_vehiculo.jsp?tipo=listar', function(r){
   if(!r.ok){ $('#misVehiculos').html('<div class="alert alert-danger">'+r.mensaje+'</div>'); return; }
   if(!r.vehiculos.length){ $('#misVehiculos').html('<p class="text-muted mb-0">Aún no tienes vehículos registrados.</p>'); return; }
   let h='<div class="list-group">'; r.vehiculos.forEach(v=>{h+='<div class="list-group-item"><strong>'+v.marca+' '+v.modelo+'</strong><br><small>Chapa: '+v.chapa+' · '+v.tipo+' · '+v.capacidad+' kg</small><br><small><i class="fas fa-boxes mr-1" style="color:#D49A2A"></i><strong>Cargas:</strong> '+(v.cargas||'Sin configurar')+'</small><div class="mt-2"><button type="button" class="btn btn-sm btn-outline-warning" onclick="configurarCargas('+v.id+',\''+(v.carga_ids||'')+'\')"><i class="fas fa-cog mr-1"></i>Configurar cargas</button></div></div>';}); h+='</div>'; $('#misVehiculos').html(h);
 });
}
function configurarCargas(id,ids){ var sel=(ids||'').split(','); $('#vehiculoCargasId').val(id); var h=''; catalogoCargas.forEach(function(x){var ck=sel.indexOf(String(x.id))>=0?' checked':'';h+='<div class="col-12 mb-2"><label class="border rounded p-2 w-100 mb-0"><input type="checkbox" class="mr-2 carga-edit" value="'+x.id+'"'+ck+'>'+x.nombre+'</label></div>';}); $('#editarTiposCarga').html(h);$('#mensajeCargas').empty();$('#modalCargas').modal('show');}
function guardarCargasVehiculo(){var vals=[];$('.carga-edit:checked').each(function(){vals.push(this.value);});if(!vals.length){$('#mensajeCargas').html('<div class="alert alert-danger mt-2">Selecciona al menos un tipo de carga.</div>');return;}$.ajax({type:'POST',url:'controlador/agregar_vehiculo.jsp',data:$.param({tipo:'guardar_cargas',id_vehiculo:$('#vehiculoCargasId').val(),tipos_carga:vals},true),dataType:'json'}).done(function(r){if(r.ok){$('#modalCargas').modal('hide');cargarMisVehiculos();$('#mensajeVehiculo').html('<div class="alert alert-success">'+r.mensaje+'</div>');}else{$('#mensajeCargas').html('<div class="alert alert-danger mt-2">'+r.mensaje+'</div>');}});}
$('#formVehiculo').on('submit',function(e){e.preventDefault(); if(!$('input[name="tipos_carga"]:checked').length){ $('#mensajeVehiculo').html('<div class="alert alert-danger">Selecciona al menos un tipo de carga.</div>'); return; } let d=$(this).serialize()+'&tipo=guardar';
 $.ajax({type:'POST',url:'controlador/agregar_vehiculo.jsp',data:d,dataType:'json'}).done(function(r){
   $('#mensajeVehiculo').html('<div class="alert alert-'+(r.ok?'success':'danger')+'">'+r.mensaje+'</div>');
   if(r.ok){ $('#formVehiculo')[0].reset(); $('#id_modelo').html('<option value="">Seleccione marca primero</option>'); cargarMisVehiculos(); }
 });
});
$(function(){cargarCatalogos();cargarMisVehiculos();});
</script>
<%@include file="footer.jsp"%>
