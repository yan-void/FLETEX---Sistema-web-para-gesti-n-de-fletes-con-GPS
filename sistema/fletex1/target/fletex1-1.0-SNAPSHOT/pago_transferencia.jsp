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
private String hp(String v){ if(v==null)return ""; return v.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;").replace("'","&#39;"); }
private String gs(double v){ return String.format(java.util.Locale.US,"%,.0f",v).replace(',', '.'); }
%>
<%
Integer uidPago=null; try{uidPago=Integer.valueOf(String.valueOf(sesion.getAttribute("id_usuario")));}catch(Exception ex){try{uidPago=Integer.valueOf(String.valueOf(sesion.getAttribute("id")));}catch(Exception ignored){}}
if(uidPago==null){response.sendRedirect("index.jsp");return;}
Integer idPedidoPago=null; try{idPedidoPago=Integer.valueOf(request.getParameter("idpedido"));}catch(Exception ex){}
if(idPedidoPago==null){response.sendRedirect("mis_pedidos_cliente.jsp");return;}
String banco="",numeroCuenta="",titular="",estadoPedido="",estadoPago="",referencia=""; double total=0,iva=0,comision=0,montoChofer=0; boolean permitido=false, cuentaDisponible=false;
Connection cp=null; PreparedStatement ps=null; ResultSet rs=null;
try{
 Class.forName("org.postgresql.Driver"); cp=com.mycompany.fletex1.util.ConexionDB.getConnection();
 ps=cp.prepareStatement("SELECT p.precio_estimado,ep.nombre_estado,p.fecha_fin_envio FROM pedidos p JOIN estados_pedido ep ON ep.id_estado_pedido=p.id_estado_pedido WHERE p.id_pedido=? AND p.id_cliente=?"); ps.setInt(1,idPedidoPago);ps.setInt(2,uidPago);rs=ps.executeQuery();
 if(!rs.next()){response.sendRedirect("mis_pedidos_cliente.jsp");return;} total=rs.getDouble(1);estadoPedido=rs.getString(2);Timestamp fechaFinEntrega=rs.getTimestamp(3);rs.close();ps.close();
 ps=cp.prepareStatement("SELECT banco,numero_cuenta,titular FROM cuenta_bancaria_fletex WHERE activa=TRUE LIMIT 1");rs=ps.executeQuery();if(rs.next()){banco=rs.getString(1);numeroCuenta=rs.getString(2);titular=rs.getString(3);cuentaDisponible=true;}rs.close();ps.close();
 ps=cp.prepareStatement("SELECT estado,COALESCE(referencia_transferencia,'') FROM pagos WHERE id_pedido=? AND id_cliente=?");ps.setInt(1,idPedidoPago);ps.setInt(2,uidPago);rs=ps.executeQuery();if(rs.next()){estadoPago=rs.getString(1);referencia=rs.getString(2);}rs.close();ps.close();
 permitido=("EN_DESTINO".equalsIgnoreCase(estadoPedido) && fechaFinEntrega!=null) || !estadoPago.isEmpty(); iva=Math.round(total/11.0);comision=Math.round(total*0.30);montoChofer=total-comision;
}catch(Exception ex){request.setAttribute("errorPago",ex.getMessage());}
finally{try{if(rs!=null)rs.close();}catch(Exception x){}try{if(ps!=null)ps.close();}catch(Exception x){}try{if(cp!=null)cp.close();}catch(Exception x){}}
String flashPago=(String)sesion.getAttribute("pago_mensaje");String tipoFlashPago=(String)sesion.getAttribute("pago_tipo");sesion.removeAttribute("pago_mensaje");sesion.removeAttribute("pago_tipo");
%>
<link rel="stylesheet" href="css/profile-shipments.css">
<div class="content-wrapper"><div class="content pt-4"><div class="container-fluid" style="max-width:980px">
  <div class="d-flex justify-content-between align-items-center flex-wrap mb-3"><div><div class="text-uppercase small font-weight-bold text-muted">FLETEX · Pago del servicio</div><h2 class="font-weight-bold mb-0">Transferencia bancaria</h2><div class="text-muted">Pedido #<%=idPedidoPago%></div></div><a class="btn btn-outline-secondary mt-2" href="mis_pedidos_cliente.jsp"><i class="fas fa-arrow-left mr-1"></i>Mis envíos</a></div>
  <% if(flashPago!=null){ %><div class="alert <%= "ok".equals(tipoFlashPago)?"alert-success":"alert-danger" %>"><%=hp(flashPago)%></div><% } %>
  <% if(request.getAttribute("errorPago")!=null){ %><div class="alert alert-danger">No se pudo cargar el pago: <%=hp(String.valueOf(request.getAttribute("errorPago")))%></div><% } %>
  <% if(!permitido){ %><div class="alert alert-warning"><i class="fas fa-clock mr-1"></i>El pago estará disponible cuando el chofer llegue a destino y finalice la entrega.</div><% } else { %>
  <div class="row">
    <div class="col-lg-7 mb-4"><div class="fx-profile-card h-100"><h3><i class="fas fa-university"></i>Cuenta bancaria de FLETEX</h3>
      <% if(!cuentaDisponible){ %><div class="alert alert-warning mb-0">FLETEX todavía no tiene una cuenta bancaria activa configurada. Comunícate con el administrador.</div><% } else { %>
      <div class="row"><div class="col-md-6 mb-3"><small class="text-muted d-block">Banco</small><strong><%=hp(banco)%></strong></div><div class="col-md-6 mb-3"><small class="text-muted d-block">Titular</small><strong><%=hp(titular)%></strong></div><div class="col-12"><small class="text-muted d-block">Número de cuenta</small><div class="d-flex align-items-center"><strong id="numeroCuentaFletex" style="font-size:1.25rem"><%=hp(numeroCuenta)%></strong><button class="btn btn-sm btn-outline-secondary ml-2" type="button" onclick="copiarCuenta()"><i class="far fa-copy"></i> Copiar</button></div></div></div>
      <% } %>
    </div></div>
    <div class="col-lg-5 mb-4"><div class="fx-profile-card h-100"><h3><i class="fas fa-receipt"></i>Resumen</h3><div class="d-flex justify-content-between mb-2"><span>Pedido</span><strong>#<%=idPedidoPago%></strong></div><div class="d-flex justify-content-between mb-2"><span>IVA 10% incluido</span><span>Gs. <%=gs(iva)%></span></div><hr><div class="d-flex justify-content-between align-items-end"><span class="font-weight-bold">Total a transferir</span><strong style="font-size:1.55rem;color:#d99100">Gs. <%=gs(total)%></strong></div><div class="small text-muted mt-2">La comisión de FLETEX y la liquidación del chofer se gestionan internamente. Tú solo debes transferir el total indicado.</div></div></div>
  </div>
  <div class="fx-profile-card mb-4"><h3><i class="fas fa-check-circle"></i>Informar transferencia</h3>
    <% if("EN_VERIFICACION".equals(estadoPago)){ %><div class="alert alert-info"><strong>Transferencia informada.</strong> Tu pago está en verificación. <% if(!referencia.isEmpty()){ %>Referencia: <strong><%=hp(referencia)%></strong>.<% } %></div><p class="text-muted mb-0">El administrador de FLETEX verificará la operación y podrá confirmarla o rechazarla.</p>
    <% } else if("CONFIRMADO".equals(estadoPago)){ %><div class="alert alert-success mb-0"><i class="fas fa-check mr-1"></i>Este pago ya fue confirmado por FLETEX.</div>
    <% } else { %>
      <% if("RECHAZADO".equals(estadoPago)){ %><div class="alert alert-danger">La transferencia informada anteriormente fue rechazada. Puedes volver a informar una nueva referencia.</div><% } %>
      <form action="controlador/pagos_cliente.jsp" method="post" onsubmit="return fletexConfirmForm(this, '¿Confirmas que ya realizaste la transferencia por el monto total indicado? El pago quedará pendiente de verificación.');"><input type="hidden" name="tipo" value="informar"><input type="hidden" name="idpedido" value="<%=idPedidoPago%>">
        <div class="form-group"><label>Referencia o número de operación</label><input class="form-control" name="referencia" maxlength="100" required placeholder="Ej.: TRX-45878963" value="<%="RECHAZADO".equals(estadoPago)?"":hp(referencia)%>"><small class="form-text text-muted">Ingresa la referencia que aparece en tu comprobante bancario. No ingreses contraseñas, PIN ni códigos de seguridad.</small></div>
        <div class="alert alert-light border"><i class="fas fa-info-circle text-warning mr-1"></i>Al presionar <strong>Ya transferí</strong>, el pago quedará <strong>EN VERIFICACIÓN</strong>. Esto todavía no significa que FLETEX haya confirmado la recepción del dinero.</div>
        <button class="btn btn-dark" type="submit" <%=!cuentaDisponible?"disabled":""%>><i class="fas fa-paper-plane mr-1"></i>Ya transferí</button>
      </form>
    <% } %>
  </div>
  <% } %>
</div></div></div>
<script>
function copiarCuenta(){var t=document.getElementById('numeroCuentaFletex').innerText;if(navigator.clipboard){navigator.clipboard.writeText(t).then(function(){alert('Número de cuenta copiado.');});}else{alert('Número de cuenta: '+t);}}
</script>
<%@include file="footer.jsp"%>
