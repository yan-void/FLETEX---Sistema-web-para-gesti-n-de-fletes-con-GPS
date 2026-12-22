<%@page pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@page import="java.util.*"%>
<%@page import="com.mycompany.fletex1.util.FacturaAnulacionService"%>
<%@include file="header.jsp"%>
<%!
String hf(String s){if(s==null)return "";return s.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;").replace("'","&#39;");}
String gsf(java.math.BigDecimal n){if(n==null)return "0";return String.format(new java.util.Locale("es","PY"),"%,.0f",n);}
%>
<%
if(Boolean.TRUE.equals(sesion.getAttribute("es_admin")) || !"CLIENTE".equals(modoActual)){response.sendRedirect("dashboard.jsp?acceso=modo_cliente");return;}
Integer idClienteFactura=null;try{idClienteFactura=Integer.valueOf(String.valueOf(sesion.getAttribute("id_usuario")));}catch(Exception e){try{idClienteFactura=Integer.valueOf(String.valueOf(sesion.getAttribute("id")));}catch(Exception ignored){}}
if(idClienteFactura==null){response.sendRedirect("index.jsp");return;}
Integer idPedidoObjetivo=null;try{idPedidoObjetivo=Integer.valueOf(request.getParameter("idpedido"));}catch(Exception ignored){}
String flashFactura=(String)sesion.getAttribute("factura_mensaje"),tipoFlashFactura=(String)sesion.getAttribute("factura_tipo");sesion.removeAttribute("factura_mensaje");sesion.removeAttribute("factura_tipo");

Connection cf=null;PreparedStatement pf=null;ResultSet rf=null;
Integer idFacturaObjetivo=null;String numeroFacturaObjetivo="";java.math.BigDecimal totalFacturaObjetivo=java.math.BigDecimal.ZERO;Timestamp fechaFacturaObjetivo=null;boolean solicitudActiva=false;
List<String[]> tiposCargaFactura=new ArrayList<String[]>();
Map<Integer,String> tiposCompatiblesFactura=new LinkedHashMap<Integer,String>();
List<String[]> detallesActuales=new ArrayList<String[]>();
String bancoFletex="",cuentaFletex="",titularFletex="";
String errorCargaFactura=null;
try{
 Class.forName("org.postgresql.Driver");cf=com.mycompany.fletex1.util.ConexionDB.getConnection();
 pf=cf.prepareStatement("SELECT banco,numero_cuenta,titular FROM cuenta_bancaria_fletex WHERE activa=true ORDER BY id_cuenta DESC LIMIT 1");rf=pf.executeQuery();if(rf.next()){bancoFletex=rf.getString(1);cuentaFletex=rf.getString(2);titularFletex=rf.getString(3);}rf.close();pf.close();rf=null;pf=null;
 if(idPedidoObjetivo!=null){
   pf=cf.prepareStatement("SELECT f.id_factura,f.numero_factura,f.total,f.fecha_emision FROM facturas f WHERE f.id_pedido=? AND f.id_cliente=? AND f.estado='EMITIDA' ORDER BY f.id_factura DESC LIMIT 1");pf.setInt(1,idPedidoObjetivo);pf.setInt(2,idClienteFactura);rf=pf.executeQuery();if(rf.next()){idFacturaObjetivo=rf.getInt(1);numeroFacturaObjetivo=rf.getString(2);totalFacturaObjetivo=rf.getBigDecimal(3);fechaFacturaObjetivo=rf.getTimestamp(4);}rf.close();pf.close();rf=null;pf=null;
   if(idFacturaObjetivo!=null){
     tiposCompatiblesFactura=FacturaAnulacionService.cargarTiposCargaCompatibles(cf,idPedidoObjetivo);
     for(Map.Entry<Integer,String> t:tiposCompatiblesFactura.entrySet())tiposCargaFactura.add(new String[]{String.valueOf(t.getKey()),t.getValue()});
     pf=cf.prepareStatement("SELECT 1 FROM solicitudes_anulacion_factura WHERE id_factura=? AND estado IN ('REVISION_CHOFER','PENDIENTE','ESPERANDO_PAGO') LIMIT 1");pf.setInt(1,idFacturaObjetivo);rf=pf.executeQuery();solicitudActiva=rf.next();rf.close();pf.close();rf=null;pf=null;
     pf=cf.prepareStatement("SELECT pdc.id_tipo_carga,tc.nombre_carga,pdc.cantidad,COALESCE(pdc.descripciones,''),COALESCE(pdc.precio_servicio,0) FROM pedidos_detalle_carga pdc JOIN tipos_carga tc ON tc.id_tipo_carga=pdc.id_tipo_carga WHERE pdc.id_pedido=? ORDER BY pdc.id_pedido_detalle_carga");pf.setInt(1,idPedidoObjetivo);rf=pf.executeQuery();while(rf.next())detallesActuales.add(new String[]{rf.getString(1),rf.getString(2),rf.getString(3),rf.getString(4),rf.getString(5)});rf.close();pf.close();rf=null;pf=null;
   }
 }
}catch(Exception e){errorCargaFactura=e.getMessage();}
finally{try{if(rf!=null)rf.close();}catch(Exception e){}try{if(pf!=null)pf.close();}catch(Exception e){}try{if(cf!=null)cf.close();}catch(Exception e){}}
%>
<link rel="stylesheet" href="css/profile-shipments.css">
<style>
.fx-billing-hero{background:linear-gradient(135deg,#202224,#30343a);color:#fff;border-radius:18px;padding:24px 28px;box-shadow:0 12px 30px rgba(0,0,0,.12)}
.fx-billing-card{border:0;border-radius:16px;box-shadow:0 7px 22px rgba(0,0,0,.07);overflow:hidden}.fx-billing-card .card-header{background:#fff;border-bottom:1px solid #eee;font-weight:800}.fx-amount{font-size:1.35rem;font-weight:900;color:#c88700}.fx-status{font-size:.72rem;font-weight:800;padding:5px 10px;border-radius:20px}.fx-status.REVISION_CHOFER{background:#fff0cd;color:#785100}.fx-status.PENDIENTE{background:#fff3cd;color:#856404}.fx-status.ESPERANDO_PAGO{background:#d1ecf1;color:#0c5460}.fx-status.APROBADA{background:#d4edda;color:#155724}.fx-status.RECHAZADA{background:#f8d7da;color:#721c24}.history-card{border:1px solid #ececec;border-left:4px solid #D49A2A;border-radius:12px;padding:16px;margin-bottom:12px;background:#fff}.mini-info{background:#f7f8fa;border-radius:10px;padding:12px}.table td,.table th{vertical-align:middle}
.fx-correccion-editor{background:#f7f8fa;border:1px solid #e9ecef;border-radius:12px;padding:18px}.fx-correccion-editor label{font-weight:700}.fx-correccion-editor textarea{min-height:38px;resize:vertical}.fx-correccion-descripcion{white-space:pre-line;min-width:180px}.fx-correccion-acciones{white-space:nowrap}.fx-correccion-incompatible{background:#fff3cd}.fx-correccion-tabla{margin-top:18px}.fx-correccion-tabla th{background:#f2f3f5}
</style>
<div class="content-wrapper"><section class="content-header"><div class="container-fluid"><div class="fx-billing-hero d-flex justify-content-between align-items-center flex-wrap"><div><div class="small text-uppercase font-weight-bold" style="color:#f5b400;letter-spacing:.08em">Facturación del cliente</div><h2 class="mb-1 font-weight-bold">Correcciones y anulaciones</h2><div style="color:rgba(255,255,255,.72)">Solicita una revisión sin borrar ni modificar la factura original.</div></div><i class="fas fa-file-invoice-dollar fa-3x" style="color:#f5b400"></i></div></div></section>
<section class="content"><div class="container-fluid">
<%if(flashFactura!=null){%><div class="alert alert-<%="ok".equals(tipoFlashFactura)?"success":"danger"%>"><%=hf(flashFactura)%></div><%}%>
<%if(errorCargaFactura!=null){%><div class="alert alert-danger"><strong>No se pudo cargar el módulo:</strong> <%=hf(errorCargaFactura)%><br><small>Verifica que hayas ejecutado V69_ANULACION_FACTURAS.sql.</small></div><%}%>

<%if(idPedidoObjetivo!=null){%>
<div class="card fx-billing-card mb-4"><div class="card-header"><i class="fas fa-receipt text-warning mr-2"></i>Factura del pedido #<%=idPedidoObjetivo%></div><div class="card-body">
<%if(idFacturaObjetivo==null){%><div class="alert alert-warning mb-0">Este pedido no tiene una factura EMITIDA disponible para solicitar corrección o anulación.</div>
<%}else{%>
<div class="row mb-3"><div class="col-md-4"><small class="text-muted d-block">Factura vigente</small><strong><%=hf(numeroFacturaObjetivo)%></strong></div><div class="col-md-4"><small class="text-muted d-block">Fecha de emisión</small><strong><%=fechaFacturaObjetivo!=null?fechaFacturaObjetivo.toString().substring(0,16):"-"%></strong></div><div class="col-md-4"><small class="text-muted d-block">Total facturado</small><span class="fx-amount">Gs. <%=gsf(totalFacturaObjetivo)%></span></div></div>
<%if(solicitudActiva){%><div class="alert alert-info mb-0"><i class="fas fa-hourglass-half mr-1"></i>Esta factura ya tiene una solicitud activa. Puedes consultar su estado más abajo.</div>
<%}else{%>
<form method="post" action="controlador/anulaciones_factura.jsp" id="formSolicitudFactura" onsubmit="return validarSolicitudFactura(this);"><input type="hidden" name="accion" value="crear"><input type="hidden" name="id_factura" value="<%=idFacturaObjetivo%>">
<div class="form-group"><label>¿Qué necesitas solicitar?</label><select class="form-control" name="tipo_solicitud" id="tipoSolicitudFactura" onchange="actualizarTipoSolicitud()" required><option value="CORRECCION_DETALLE">Corregir los tipos o detalles de la carga</option><option value="SERVICIO_NO_REALIZADO">Anular porque el servicio no se realizó</option></select></div>
<div class="alert alert-light border" id="avisoCorreccion"><i class="fas fa-info-circle text-warning mr-1"></i>Los cambios se guardan como una <strong>propuesta</strong>. El chofer asignado registra su conformidad u objeción y el administrador resuelve. El pedido y la factura actual no se modifican hasta la aprobación.</div>
<div id="bloqueDetallesCorreccion">
  <h5 class="font-weight-bold mb-3"><i class="fas fa-boxes text-warning mr-2"></i>Detalle corregido propuesto</h5>
  <p class="text-muted small">Agrega o modifica lo transportado como al crear tu pedido. Solo puedes elegir tipos de carga habilitados para el vehículo asignado a este envío.</p>
  <%if(tiposCargaFactura.isEmpty()){%><div class="alert alert-warning">Este envío no tiene un vehículo con tipos de carga habilitados. Contacta al administrador para revisar el vehículo asignado antes de solicitar una corrección.</div><%}%>
  <div class="alert alert-danger d-none" id="errorCorreccionFactura" role="alert"></div>
  <div class="fx-correccion-editor">
    <div class="row align-items-start">
      <div class="col-md-5"><div class="form-group"><label for="tipoCargaCorreccion">Tipo de carga <span class="text-danger">*</span></label><select class="form-control" id="tipoCargaCorreccion"><option value="">Seleccione un tipo de carga</option><%for(String[] t:tiposCargaFactura){%><option value="<%=t[0]%>"><%=hf(t[1])%></option><%}%></select></div></div>
      <div class="col-md-2"><div class="form-group"><label for="cantidadCorreccion">Cantidad <span class="text-danger">*</span></label><input class="form-control" id="cantidadCorreccion" type="number" min="1" max="2147483647" step="1" value="1"></div></div>
      <div class="col-md-3"><div class="form-group"><label for="descripcionCorreccion">Descripción <span class="text-danger">*</span></label><textarea class="form-control" id="descripcionCorreccion" rows="1" maxlength="1000" placeholder="Ej: silla, heladera, cocina a gas"></textarea></div></div>
      <div class="col-md-2"><div class="form-group"><label class="d-none d-md-block">&nbsp;</label><button class="btn btn-primary btn-block" type="button" id="agregarDetalleCorreccion"><i class="fas fa-plus mr-1"></i>Agregar</button></div></div>
    </div>
    <div id="avisoEdicionCorreccion" class="d-none small"><span class="font-weight-bold mr-2">Estás editando un detalle.</span><button class="btn btn-sm btn-outline-secondary" type="button" id="cancelarEdicionCorreccion">Cancelar edición</button></div>
    <small class="text-muted">Los objetos del mismo tipo se agrupan. La cantidad es informativa: se cobra una tarifa por cada tipo de carga diferente.</small>
  </div>
  <div class="table-responsive fx-correccion-tabla"><table class="table table-striped table-bordered"><thead><tr><th>Tipo de carga</th><th>Cantidad</th><th>Descripción</th><th>Acción</th></tr></thead><tbody id="filasDetalleCorreccion">
    <%for(String[] d:detallesActuales){%><tr data-detalle-correccion data-nombre-carga="<%=hf(d[1])%>"><td><%=hf(d[1])%><input type="hidden" name="id_tipo_carga" value="<%=d[0]%>"></td><td><%=hf(d[2])%><input type="hidden" name="cantidad" value="<%=hf(d[2])%>"></td><td class="fx-correccion-descripcion"><%=hf(d[3])%><input type="hidden" name="descripcion" value="<%=hf(d[3])%>"></td><td class="text-muted small">Detalle actual</td></tr><%}%>
  </tbody></table></div>
  <div class="small text-muted" id="resumenDetalleFactura" aria-live="polite"></div>
</div>
<div class="form-group mt-3"><label>Motivo de la solicitud</label><textarea class="form-control" name="motivo" rows="4" minlength="10" maxlength="2000" required placeholder="Explica qué está incorrecto y qué debería cambiarse."></textarea></div>
<div class="alert alert-warning d-none" id="avisoNoRealizado"><strong>Servicio no realizado:</strong> si el administrador aprueba, la factura quedará ANULADA, el pedido pasará a CANCELADO y se generará un reembolso pendiente por el total abonado.</div>
<button class="btn btn-dark"><i class="fas fa-paper-plane mr-1"></i>Enviar solicitud</button> <a href="mis_pedidos_cliente.jsp" class="btn btn-outline-secondary">Volver</a>
</form>
<%}%><%}%></div></div>
<%}%>

<div class="card fx-billing-card"><div class="card-header"><i class="fas fa-history text-warning mr-2"></i>Mis solicitudes de facturación</div><div class="card-body">
<%
Connection ch=null;PreparedStatement ph=null;ResultSet rh=null;boolean haySolicitudes=false;
try{Class.forName("org.postgresql.Driver");ch=com.mycompany.fletex1.util.ConexionDB.getConnection();
String sqlHist="SELECT s.id_solicitud,s.tipo_solicitud,s.motivo,s.estado,s.monto_factura_original,s.monto_nuevo_propuesto,s.diferencia,s.fecha_solicitud,s.observacion_admin,s.revision_chofer,s.observacion_chofer,s.fecha_revision_chofer,f.numero_factura,f.id_pedido,fn.numero_factura AS factura_nueva,r.id_reembolso,r.monto AS reembolso_monto,r.estado AS reembolso_estado,r.banco_destino,r.numero_cuenta_destino,r.titular_destino,r.referencia_transferencia AS reembolso_ref,c.id_cobro,c.monto AS cobro_monto,c.estado AS cobro_estado,c.referencia_transferencia AS cobro_ref FROM solicitudes_anulacion_factura s JOIN facturas f ON f.id_factura=s.id_factura LEFT JOIN facturas fn ON fn.id_factura=s.id_factura_nueva LEFT JOIN reembolsos r ON r.id_solicitud=s.id_solicitud LEFT JOIN cobros_adicionales_factura c ON c.id_solicitud=s.id_solicitud WHERE s.id_cliente=? ORDER BY s.id_solicitud DESC";
ph=ch.prepareStatement(sqlHist);ph.setInt(1,idClienteFactura);rh=ph.executeQuery();while(rh.next()){haySolicitudes=true;String est=rh.getString("estado"),tipo=rh.getString("tipo_solicitud"),cobroEst=rh.getString("cobro_estado");%>
<div class="history-card"><div class="d-flex justify-content-between align-items-start flex-wrap"><div><strong>Solicitud #<%=rh.getInt("id_solicitud")%></strong> · Factura <%=hf(rh.getString("numero_factura"))%><div class="small text-muted">Pedido #<%=rh.getInt("id_pedido")%> · <%=rh.getTimestamp("fecha_solicitud").toString().substring(0,16)%></div></div><span class="fx-status <%=est%>"><%=hf(est.replace('_',' '))%></span></div>
<div class="row mt-3"><div class="col-md-4 mb-2"><div class="mini-info"><small class="text-muted d-block">Tipo</small><strong><%="SERVICIO_NO_REALIZADO".equals(tipo)?"Servicio no realizado":"Corrección de detalle"%></strong></div></div><div class="col-md-4 mb-2"><div class="mini-info"><small class="text-muted d-block">Factura original</small><strong>Gs. <%=gsf(rh.getBigDecimal("monto_factura_original"))%></strong></div></div><div class="col-md-4 mb-2"><div class="mini-info"><small class="text-muted d-block">Nuevo total propuesto</small><strong>Gs. <%=gsf(rh.getBigDecimal("monto_nuevo_propuesto"))%></strong></div></div></div>
<%if("REVISION_CHOFER".equals(est)){%><div class="alert alert-warning mt-2">El chofer asignado está revisando tu solicitud. Luego pasará al administrador.</div><%}%><%if(rh.getTimestamp("fecha_revision_chofer")!=null){%><div class="alert alert-light border mt-2"><strong>Revisión del chofer:</strong> <%="CONFORME".equals(rh.getString("revision_chofer"))?"Conforme":"Con objeción"%><br><span style="white-space:pre-line"><%=hf(rh.getString("observacion_chofer"))%></span></div><%}%><a class="btn btn-sm btn-outline-dark mb-2" href="detalle_carga_envio.jsp?idpedido=<%=rh.getInt("id_pedido")%>">Ver checklist y cargas adicionales</a>
<div class="small"><strong>Motivo:</strong> <%=hf(rh.getString("motivo"))%></div><%if(rh.getString("observacion_admin")!=null&&!rh.getString("observacion_admin").trim().isEmpty()){%><div class="small mt-1"><strong>Respuesta del administrador:</strong> <%=hf(rh.getString("observacion_admin"))%></div><%}%>
<%if("ESPERANDO_PAGO".equals(est)){%><div class="alert alert-info mt-3 mb-0"><strong>Corrección aprobada con diferencia a pagar:</strong> Gs. <%=gsf(rh.getBigDecimal("cobro_monto"))%>.<br>Transfiere a <strong><%=hf(bancoFletex)%></strong> · cuenta <strong><%=hf(cuentaFletex)%></strong> · titular <strong><%=hf(titularFletex)%></strong>.</div>
<%if("PENDIENTE".equals(cobroEst)||"RECHAZADO".equals(cobroEst)){%><form class="mt-3" method="post" action="controlador/anulaciones_factura.jsp" onsubmit="return fletexConfirmForm(this,'¿Confirmas que ya realizaste la transferencia adicional?');"><input type="hidden" name="accion" value="informar_cobro"><input type="hidden" name="id_solicitud" value="<%=rh.getInt("id_solicitud")%>"><div class="input-group"><input class="form-control" name="referencia" required maxlength="120" placeholder="Referencia de la transferencia"><div class="input-group-append"><button class="btn btn-warning"><i class="fas fa-paper-plane mr-1"></i>Informar pago</button></div></div><%if("RECHAZADO".equals(cobroEst)){%><small class="text-danger">La referencia anterior fue rechazada. Puedes informar una nueva.</small><%}%></form>
<%}else if("EN_VERIFICACION".equals(cobroEst)){%><div class="small text-info mt-2"><i class="fas fa-clock mr-1"></i>Transferencia adicional en verificación. Referencia: <strong><%=hf(rh.getString("cobro_ref"))%></strong></div><%}%><%}%>
<%if(rh.getObject("id_reembolso")!=null){String erc=rh.getString("reembolso_estado");boolean tieneCuentaReembolso=rh.getString("numero_cuenta_destino")!=null&&!rh.getString("numero_cuenta_destino").trim().isEmpty();%><div class="alert alert-<%="REALIZADO".equals(erc)?"success":"warning"%> mt-3 mb-0"><i class="fas fa-undo-alt mr-1"></i>Reembolso: <strong>Gs. <%=gsf(rh.getBigDecimal("reembolso_monto"))%></strong> · <%=hf(erc)%><%if(tieneCuentaReembolso){%><div class="small mt-1"><i class="fas fa-university mr-1"></i><%=hf(rh.getString("banco_destino"))%> · <%=hf(rh.getString("numero_cuenta_destino"))%> · <%=hf(rh.getString("titular_destino"))%></div><%}%><%if("REALIZADO".equals(erc)&&rh.getString("reembolso_ref")!=null){%><div class="small mt-1"><i class="fas fa-receipt mr-1"></i>Referencia de devolución: <strong><%=hf(rh.getString("reembolso_ref"))%></strong></div><%}%></div><%if("PENDIENTE".equals(erc)){%><form method="post" action="controlador/anulaciones_factura.jsp" class="mt-2 border rounded p-3 bg-light"><input type="hidden" name="accion" value="datos_reembolso"><input type="hidden" name="id_reembolso" value="<%=rh.getInt("id_reembolso")%>"><div class="small font-weight-bold mb-2">Cuenta para recibir la devolución</div><div class="form-row"><div class="col-md-4 mb-2"><input class="form-control form-control-sm" name="banco" maxlength="100" required placeholder="Banco" value="<%=hf(rh.getString("banco_destino"))%>"></div><div class="col-md-4 mb-2"><input class="form-control form-control-sm" name="numero_cuenta" maxlength="100" required placeholder="Número de cuenta" value="<%=hf(rh.getString("numero_cuenta_destino"))%>"></div><div class="col-md-4 mb-2"><input class="form-control form-control-sm" name="titular" maxlength="150" required placeholder="Titular de la cuenta" value="<%=hf(rh.getString("titular_destino"))%>"></div></div><button class="btn btn-sm btn-dark"><i class="fas fa-save mr-1"></i><%=tieneCuentaReembolso?"Actualizar cuenta":"Guardar cuenta"%></button></form><%}%><%}%>
<%if(rh.getString("factura_nueva")!=null){%><div class="mt-3"><span class="badge badge-success p-2">Nueva factura: <%=hf(rh.getString("factura_nueva"))%></span> <a target="_blank" class="btn btn-sm btn-outline-secondary" href="controlador/comprobante_servicio.jsp?idpedido=<%=rh.getInt("id_pedido")%>"><i class="fas fa-file-pdf mr-1"></i>Ver factura vigente</a></div><%}%>
</div>
<%}}catch(Exception e){%><div class="alert alert-danger">No se pudo cargar el historial: <%=hf(e.getMessage())%></div><%}finally{try{if(rh!=null)rh.close();}catch(Exception e){}try{if(ph!=null)ph.close();}catch(Exception e){}try{if(ch!=null)ch.close();}catch(Exception e){}}if(!haySolicitudes){%><div class="text-center text-muted py-4"><i class="far fa-file-alt fa-2x mb-2"></i><div>Todavía no tienes solicitudes de corrección o anulación.</div></div><%}%>
</div></div>
</div></section></div>
<script src="js/factura-correccion.js?v=71"></script>
<script>FletexCorreccionFactura.iniciar();</script>
<%@include file="footer.jsp"%>
