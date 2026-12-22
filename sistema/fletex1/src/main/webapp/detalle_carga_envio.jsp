<%@page pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@page import="com.mycompany.fletex1.util.CargaChecklistService"%>
<%@include file="header.jsp"%>
<%@include file="WEB-INF/jspf/carga_helpers.jspf"%>
<%
Integer usuarioDetalle=null;try{usuarioDetalle=Integer.valueOf(String.valueOf(sesion.getAttribute("id_usuario")));}catch(Exception e){try{usuarioDetalle=Integer.valueOf(String.valueOf(sesion.getAttribute("id")));}catch(Exception ignored){}}
CargaChecklistService.Pedido detalleCarga=null;String errorDetalle=null;
try(Connection cd=com.mycompany.fletex1.util.ConexionDB.getConnection()){
    if(usuarioDetalle==null)throw new Exception("No se pudo identificar tu sesión.");
    detalleCarga=CargaChecklistService.cargarParaConsulta(cd,Integer.parseInt(request.getParameter("idpedido")),usuarioDetalle,rolEsAdmin,"CHOFER".equals(modoActual));
}catch(Exception e){errorDetalle=e.getMessage();}
String mensajeDetalle=(String)sesion.getAttribute("checklist_mensaje"),tipoDetalle=(String)sesion.getAttribute("checklist_tipo");sesion.removeAttribute("checklist_mensaje");sesion.removeAttribute("checklist_tipo");
%>
<link rel="stylesheet" href="css/revision-carga.css?v=72">
<div class="content-wrapper"><section class="content pt-4"><div class="container-fluid">
<div class="fx-carga-head"><h1><i class="fas fa-boxes mr-2"></i>Registro de carga del envío</h1><p>Consulta los artículos declarados, lo cargado y el resultado de la entrega.</p></div>
<%if(mensajeDetalle!=null){%><div class="alert alert-<%="success".equals(tipoDetalle)?"success":"danger"%>"><%=hc(mensajeDetalle)%></div><%}%>
<%if(errorDetalle!=null){%><div class="alert alert-danger"><%=hc(errorDetalle)%></div><%}else{boolean clienteDetalle=!rolEsAdmin&&"CLIENTE".equals(modoActual)&&detalleCarga.cliente==usuarioDetalle;%>
<h4 class="font-weight-bold">Pedido #<%=detalleCarga.id%></h4>
<div class="mb-3"><%if(rolEsAdmin){%><a class="btn btn-outline-secondary" href="admin_anulaciones_factura.jsp">Volver a las solicitudes</a><%}else if("CHOFER".equals(modoActual)){%><a class="btn btn-outline-secondary mr-1" href="gestiones_chofer.jsp">Revisiones y devoluciones</a><a class="btn btn-dark" href="checklist_carga.jsp?idpedido=<%=detalleCarga.id%>">Abrir checklist del envío</a><%}else{%><a class="btn btn-outline-secondary mr-1" href="mis_pedidos_cliente.jsp">Volver a mis envíos</a><%if(detalleCarga.estado==6){%><a class="btn btn-dark" href="solicitudes_factura.jsp?idpedido=<%=detalleCarga.id%>">Solicitar revisión de factura</a><%}%><%}%></div>
<div class="alert alert-light border">Checklist de origen: <strong><%=detalleCarga.checklistOrigen==null?"Sin registro confirmado":detalleCarga.checklistOrigen%></strong><br>Checklist de destino: <strong><%=detalleCarga.checklistDestino==null?"Sin registro confirmado":detalleCarga.checklistDestino%></strong><br>Las observaciones y cargas adicionales respaldan una revisión. El administrador resuelve las solicitudes de facturación.</div>
<%for(CargaChecklistService.Articulo articuloDetalle:detalleCarga.articulos){%>
<div class="fx-carga-card"><div class="d-flex justify-content-between flex-wrap"><h5><%=hc(articuloDetalle.nombreTipo)%> · <%=articuloDetalle.declarada%> unidades</h5><%if(articuloDetalle.adicional){%><span class="fx-etiqueta">Carga adicional declarada en <%=hc(articuloDetalle.faseAlta.toLowerCase())%></span><%}%></div><p class="fx-carga-notas"><%=hc(articuloDetalle.descripcion)%></p>
<%if(articuloDetalle.historico){%><div class="alert alert-light border small">Detalle histórico agrupado. Las cantidades anteriores al checklist no constituyen una verificación de carga.</div><%}%>
<div class="row"><div class="col-md-6"><strong>Origen: <%=hc(ec(articuloDetalle.origen))%></strong><div>Cantidad: <%=articuloDetalle.cargada%><%if("SIN_VERIFICAR".equals(articuloDetalle.origen)){%> (según el detalle histórico, sin verificación)<%}%></div><p class="fx-carga-notas"><%=hc(articuloDetalle.obsOrigen)%></p></div><div class="col-md-6"><strong>Destino: <%=hc(ec(articuloDetalle.destino))%></strong><div>Entregado: <%=articuloDetalle.entregada%></div><p class="fx-carga-notas"><%=hc(articuloDetalle.obsDestino)%></p></div></div>
<%if(articuloDetalle.adicional){%><div class="border-top pt-3"><strong>Respuesta del cliente: <%=hc(ec(articuloDetalle.conformidad))%></strong><p class="fx-carga-notas"><%=hc(articuloDetalle.obsCliente)%></p>
<%if(clienteDetalle&&"PENDIENTE".equals(articuloDetalle.conformidad)){%><p class="small text-muted">Confirma si este artículo adicional realmente se transportó. Tu respuesta no autoriza cobros automáticos.</p><form method="post" action="controlador/checklist_carga.jsp" onsubmit="return fletexConfirmForm(this,'¿Registrar tu respuesta sobre esta carga adicional?');"><input type="hidden" name="accion" value="responder_adicional"><input type="hidden" name="idpedido" value="<%=detalleCarga.id%>"><input type="hidden" name="id_articulo" value="<%=articuloDetalle.id%>"><div class="form-group"><select class="form-control" name="decision" required><option value="">Selecciona tu respuesta</option><option value="ACEPTADA">Sí, confirmo que este artículo adicional se transportó</option><option value="OBJETADA">No estoy de acuerdo con este registro</option></select></div><div class="form-group"><textarea class="form-control" name="observacion_cliente" maxlength="1000" rows="2" placeholder="Explicación obligatoria si no estás de acuerdo"></textarea></div><button class="btn btn-dark">Enviar respuesta</button></form><%}%></div><%}%>
</div><%}if(detalleCarga.articulos.isEmpty()){%><div class="fx-carga-card text-muted">No hay artículos registrados para este pedido.</div><%}%><%}%>
</div></section></div>
<%@include file="footer.jsp"%>
