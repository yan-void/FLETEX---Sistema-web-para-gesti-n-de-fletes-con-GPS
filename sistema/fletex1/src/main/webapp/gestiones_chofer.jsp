<%@page pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@include file="header.jsp"%>
<%@include file="WEB-INF/jspf/carga_helpers.jspf"%>
<%
Integer usuarioGestiones=null;try{usuarioGestiones=Integer.valueOf(String.valueOf(sesion.getAttribute("id_usuario")));}catch(Exception e){try{usuarioGestiones=Integer.valueOf(String.valueOf(sesion.getAttribute("id")));}catch(Exception ignored){}}
if(usuarioGestiones==null){response.sendRedirect("index.jsp");return;}
String mensajeGestiones=(String)sesion.getAttribute("chofer_gestion_mensaje"),tipoGestiones=(String)sesion.getAttribute("chofer_gestion_tipo");sesion.removeAttribute("chofer_gestion_mensaje");sesion.removeAttribute("chofer_gestion_tipo");
%>
<link rel="stylesheet" href="css/revision-carga.css?v=72">
<div class="content-wrapper"><section class="content pt-4"><div class="container-fluid">
<div class="fx-carga-head"><h1><i class="fas fa-clipboard-check mr-2"></i>Revisiones y devoluciones</h1><p>Revisa lo declarado por el cliente y consulta el dinero que debes devolver a FLETEX.</p></div>
<%if(mensajeGestiones!=null){%><div class="alert alert-<%="success".equals(tipoGestiones)?"success":"danger"%>"><%=hc(mensajeGestiones)%></div><%}%>
<%
try(Connection cg=com.mycompany.fletex1.util.ConexionDB.getConnection()){
String bancoG="",cuentaG="",titularG="";
try(PreparedStatement ps=cg.prepareStatement("SELECT banco,numero_cuenta,titular FROM cuenta_bancaria_fletex WHERE activa=TRUE ORDER BY id_cuenta DESC LIMIT 1");ResultSet rs=ps.executeQuery()){if(rs.next()){bancoG=rs.getString(1);cuentaG=rs.getString(2);titularG=rs.getString(3);}}
java.math.BigDecimal deudaG=java.math.BigDecimal.ZERO;int revisionesG=0;
try(PreparedStatement ps=cg.prepareStatement("SELECT COALESCE(SUM(monto),0) FROM ajustes_liquidacion_chofer WHERE id_chofer=? AND tipo='REINTEGRO' AND estado IN ('PENDIENTE','EN_VERIFICACION')")){ps.setInt(1,usuarioGestiones);try(ResultSet rs=ps.executeQuery()){if(rs.next())deudaG=rs.getBigDecimal(1);}}
try(PreparedStatement ps=cg.prepareStatement("SELECT COUNT(*) FROM solicitudes_anulacion_factura WHERE id_chofer_revisor=? AND estado='REVISION_CHOFER'")){ps.setInt(1,usuarioGestiones);try(ResultSet rs=ps.executeQuery()){if(rs.next())revisionesG=rs.getInt(1);}}
%>
<div class="fx-carga-resumen"><div><small>Devoluciones a FLETEX pendientes de confirmar</small><strong class="text-danger">Gs. <%=gc(deudaG)%></strong><a href="#reintegros">Ver devoluciones</a></div><div><small>Solicitudes que debes revisar</small><strong><%=revisionesG%></strong><a href="#revisiones">Revisar solicitudes</a></div></div>
<h4 class="font-weight-bold mb-3" id="reintegros">Devoluciones y ajustes de tus pagos</h4>
<p class="text-muted">Si ya recibiste tu liquidación y la factura baja, debes devolver la parte cobrada de más. Si se anula todo el servicio, corresponde devolver el total recibido por ese envío. FLETEX confirma cada transferencia.</p>
<%
boolean hayAjustesG=false;
String sqlG="SELECT a.*,f.id_pedido,s.tipo_solicitud,s.monto_factura_original,s.monto_nuevo_propuesto,c.referencia AS ultima_referencia,c.estado AS comprobante_estado,c.observacion_admin AS comprobante_observacion FROM ajustes_liquidacion_chofer a JOIN solicitudes_anulacion_factura s ON s.id_solicitud=a.id_solicitud JOIN facturas f ON f.id_factura=s.id_factura LEFT JOIN LATERAL (SELECT referencia,estado,observacion_admin FROM comprobantes_reintegro_chofer WHERE id_ajuste=a.id_ajuste ORDER BY id_comprobante DESC LIMIT 1) c ON TRUE WHERE a.id_chofer=? ORDER BY CASE a.estado WHEN 'PENDIENTE' THEN 0 WHEN 'EN_VERIFICACION' THEN 1 ELSE 2 END,a.id_ajuste DESC";
try(PreparedStatement ps=cg.prepareStatement(sqlG)){ps.setInt(1,usuarioGestiones);try(ResultSet rs=ps.executeQuery()){while(rs.next()){
hayAjustesG=true;String estadoG=rs.getString("estado");boolean reintegroG="REINTEGRO".equals(rs.getString("tipo"));boolean pendienteG="PENDIENTE".equals(estadoG);
%>
<div class="fx-carga-card <%=reintegroG&&pendienteG?"fx-deuda":""%>">
<div class="d-flex justify-content-between flex-wrap"><h5><%=reintegroG?"Devolución a FLETEX":"Pago adicional de FLETEX"%> · Pedido #<%=rs.getInt("id_pedido")%></h5><span class="fx-etiqueta"><%=hc(ec(estadoG))%></span></div>
<div class="small text-muted mb-2">Solicitud #<%=rs.getInt("id_solicitud")%> · <%="SERVICIO_NO_REALIZADO".equals(rs.getString("tipo_solicitud"))?"Anulación completa del servicio":"Corrección del detalle facturado"%></div>
<div class="<%=reintegroG?"fx-monto text-danger":"h4 text-info"%>"><%=reintegroG&&pendienteG?"Debes devolver a FLETEX: ":"Importe: "%>Gs. <%=gc(rs.getBigDecimal("monto"))%></div>
<div class="small">Factura original: Gs. <%=gc(rs.getBigDecimal("monto_factura_original"))%> · Nuevo total: Gs. <%=gc(rs.getBigDecimal("monto_nuevo_propuesto"))%></div>
<%if("ANULADO".equals(estadoG)){%><p class="text-muted mb-0 mt-2">Este ajuste fue sustituido por una corrección posterior. Consulta los ajustes pendientes vigentes.</p>
<%}else if(reintegroG&&pendienteG){boolean cuentaListaG=bancoG!=null&&!bancoG.trim().isEmpty()&&cuentaG!=null&&!cuentaG.trim().isEmpty()&&titularG!=null&&!titularG.trim().isEmpty();%>
<div class="fx-banco"><strong>Cuenta de FLETEX para recibir tu devolución</strong><br>Banco: <%=hc(bancoG)%><br>Cuenta: <strong><%=hc(cuentaG)%></strong><br>Titular: <%=hc(titularG)%></div>
<%if("RECHAZADO".equals(rs.getString("comprobante_estado"))){%><div class="alert alert-danger">La referencia <strong><%=hc(rs.getString("ultima_referencia"))%></strong> fue rechazada: <%=hc(rs.getString("comprobante_observacion"))%>. Revisa los datos e informa nuevamente tu transferencia.</div><%}%>
<%if(cuentaListaG){%><form method="post" action="controlador/gestiones_chofer.jsp" onsubmit="return fletexConfirmForm(this,'¿Confirmas que transferiste este importe a FLETEX? La empresa verificará la recepción.');"><input type="hidden" name="accion" value="informar_reintegro"><input type="hidden" name="id_ajuste" value="<%=rs.getInt("id_ajuste")%>"><label for="referenciaAjuste<%=rs.getInt("id_ajuste")%>">Referencia de tu transferencia</label><div class="input-group"><input id="referenciaAjuste<%=rs.getInt("id_ajuste")%>" class="form-control" name="referencia" required minlength="3" maxlength="120" placeholder="N.º de operación bancaria"><div class="input-group-append"><button class="btn btn-danger"><i class="fas fa-paper-plane mr-1"></i>Informar devolución realizada</button></div></div></form>
<%}else{%><div class="alert alert-warning">FLETEX debe completar su cuenta bancaria para que puedas informar la devolución.</div><%}%>
<%}else if(reintegroG&&"EN_VERIFICACION".equals(estadoG)){%><div class="alert alert-info mt-3 mb-0">Informaste la transferencia <strong><%=hc(rs.getString("ultima_referencia"))%></strong>. Esperando confirmación de FLETEX.</div>
<%}else if("REALIZADO".equals(estadoG)){%><div class="text-success mt-2"><i class="fas fa-check-circle mr-1"></i><%=reintegroG?"FLETEX confirmó que recibió tu devolución.":"FLETEX registró el pago adicional a tu favor."%> Referencia: <strong><%=hc(rs.getString("referencia_transferencia"))%></strong></div>
<%}else{%><p class="text-info mt-2 mb-0">FLETEX tiene pendiente transferirte este pago adicional.</p><%}%>
<%if(reintegroG){%><details class="mt-3"><summary>Historial de transferencias informadas</summary><ul class="mt-2 mb-0"><%try(PreparedStatement pc=cg.prepareStatement("SELECT referencia,estado,fecha_informado,observacion_admin FROM comprobantes_reintegro_chofer WHERE id_ajuste=? ORDER BY id_comprobante")){pc.setInt(1,rs.getInt("id_ajuste"));try(ResultSet rc=pc.executeQuery()){while(rc.next()){%><li><%=hc(rc.getString(1))%> · <%=hc(ec(rc.getString(2)))%> · <%=rc.getTimestamp(3)%><%if(rc.getString(4)!=null){%> · <%=hc(rc.getString(4))%><%}%></li><%}}}%></ul></details><%}%>
</div>
<%}}}if(!hayAjustesG){%><div class="fx-carga-card text-muted">No tienes devoluciones ni ajustes de liquidación registrados.</div><%}%>

<h4 class="font-weight-bold mt-4 mb-3" id="revisiones">Solicitudes de clientes que debes revisar</h4>
<p class="text-muted">Compara lo facturado con la propuesta y explica lo que realmente ocurrió. Tu objeción también llega al administrador; la decisión final corresponde a FLETEX.</p>
<%
boolean hayRevisionesG=false;
String sqlR="SELECT s.*,f.id_pedido,f.numero_factura,u.nombre||' '||u.apellido AS cliente FROM solicitudes_anulacion_factura s JOIN facturas f ON f.id_factura=s.id_factura JOIN usuarios u ON u.id_usuario=s.id_cliente WHERE s.id_chofer_revisor=? ORDER BY CASE s.estado WHEN 'REVISION_CHOFER' THEN 0 ELSE 1 END,s.id_solicitud DESC";
try(PreparedStatement ps=cg.prepareStatement(sqlR)){ps.setInt(1,usuarioGestiones);try(ResultSet rs=ps.executeQuery()){while(rs.next()){hayRevisionesG=true;int idSR=rs.getInt("id_solicitud");%>
<div class="fx-carga-card fx-revision"><div class="d-flex justify-content-between flex-wrap"><h5>Solicitud #<%=idSR%> · Pedido #<%=rs.getInt("id_pedido")%></h5><span class="fx-etiqueta"><%=hc(ec(rs.getString("estado")))%></span></div>
<p><strong><%=hc(rs.getString("cliente"))%></strong> · Factura <%=hc(rs.getString("numero_factura"))%><br><%="SERVICIO_NO_REALIZADO".equals(rs.getString("tipo_solicitud"))?"Solicita anular porque el servicio no se realizó.":"Solicita corregir el detalle facturado."%></p>
<p class="fx-carga-notas"><strong>Motivo del cliente:</strong> <%=hc(rs.getString("motivo"))%></p>
<p>Importe actual: <strong>Gs. <%=gc(rs.getBigDecimal("monto_factura_original"))%></strong> · Propuesto: <strong>Gs. <%=gc(rs.getBigDecimal("monto_nuevo_propuesto"))%></strong></p>
<a class="btn btn-sm btn-outline-dark mb-3" href="detalle_carga_envio.jsp?idpedido=<%=rs.getInt("id_pedido")%>"><i class="fas fa-boxes mr-1"></i>Consultar checklist y cargas adicionales</a>
<details class="mb-3"><summary>Comparar factura y detalle propuesto</summary><div class="row mt-3"><div class="col-lg-6"><h6>Factura original</h6><ul><%try(PreparedStatement pd=cg.prepareStatement("SELECT descripcion FROM factura_detalle WHERE id_factura=? ORDER BY id_factura_detalle")){pd.setInt(1,rs.getInt("id_factura"));try(ResultSet rd=pd.executeQuery()){while(rd.next()){%><li class="fx-carga-notas"><%=hc(rd.getString(1))%></li><%}}}%></ul></div><div class="col-lg-6"><h6>Detalle propuesto</h6><%if("SERVICIO_NO_REALIZADO".equals(rs.getString("tipo_solicitud"))){%><p>Anulación completa del servicio.</p><%}else{%><ul><%try(PreparedStatement pd=cg.prepareStatement("SELECT tc.nombre_carga,d.cantidad,d.descripcion FROM solicitud_anulacion_detalle d JOIN tipos_carga tc ON tc.id_tipo_carga=d.id_tipo_carga WHERE d.id_solicitud=? ORDER BY d.id_detalle")){pd.setInt(1,idSR);try(ResultSet rd=pd.executeQuery()){while(rd.next()){%><li class="fx-carga-notas"><strong><%=hc(rd.getString(1))%></strong> · <%=rd.getInt(2)%> unidades<br><%=hc(rd.getString(3))%></li><%}}}%></ul><%}%></div></div></details>
<%if("REVISION_CHOFER".equals(rs.getString("estado"))){%><form method="post" action="controlador/gestiones_chofer.jsp" onsubmit="return fletexConfirmForm(this,'¿Enviar tu revisión al administrador? Tu respuesta quedará registrada.');"><input type="hidden" name="accion" value="revisar_solicitud"><input type="hidden" name="id_solicitud" value="<%=idSR%>"><div class="form-group"><label>Tu respuesta</label><select class="form-control" name="decision" required><option value="">Selecciona una respuesta</option><option value="CONFORME">Estoy conforme con lo que solicita el cliente</option><option value="OBJECION">Tengo una objeción: lo ocurrido fue diferente</option></select></div><div class="form-group"><label>Explica qué ocurrió con el servicio y la carga</label><textarea class="form-control" name="observacion" minlength="10" maxlength="2000" rows="3" required></textarea></div><button class="btn btn-dark">Enviar revisión a FLETEX</button></form>
<%}else{%><p class="fx-carga-notas"><strong>Tu revisión:</strong> <%=hc(ec(rs.getString("revision_chofer")))%><br><%=hc(rs.getString("observacion_chofer"))%></p><%if(rs.getString("observacion_admin")!=null){%><p class="fx-carga-notas mb-0"><strong>Respuesta de FLETEX:</strong> <%=hc(rs.getString("observacion_admin"))%></p><%}%><%}%>
</div>
<%}}}if(!hayRevisionesG){%><div class="fx-carga-card text-muted">No tienes solicitudes de revisión asignadas.</div><%}%>
<%}catch(Exception e){%><div class="alert alert-danger">No se pudieron cargar las gestiones: <%=hc(e.getMessage())%><br>Verifica que se haya aplicado la actualización V72.</div><%}%>
</div></section></div>
<%@include file="footer.jsp"%>
