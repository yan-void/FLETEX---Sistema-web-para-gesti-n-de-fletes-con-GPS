<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%
request.setCharacterEncoding("UTF-8");
HttpSession sp=request.getSession(false);
if(sp==null || !"1".equals(String.valueOf(sp.getAttribute("logueado")))){response.sendRedirect("../index.jsp");return;}
boolean pagoEsAdmin=Boolean.TRUE.equals(sp.getAttribute("es_admin"));
String pagoModo=sp.getAttribute("modo_actual")!=null?String.valueOf(sp.getAttribute("modo_actual")):"CLIENTE";
if(pagoEsAdmin){response.sendRedirect("../dashboard.jsp?acceso=solo_admin");return;}
if(!"CLIENTE".equals(pagoModo)){response.sendRedirect("../dashboard.jsp?acceso=modo_cliente");return;}
Integer uid=null;try{uid=Integer.valueOf(String.valueOf(sp.getAttribute("id_usuario")));}catch(Exception e){try{uid=Integer.valueOf(String.valueOf(sp.getAttribute("id")));}catch(Exception x){}}
if(uid==null){response.sendRedirect("../index.jsp");return;}
String tipo=request.getParameter("tipo");Integer idPedido=null;try{idPedido=Integer.valueOf(request.getParameter("idpedido"));}catch(Exception e){}
if(idPedido==null){sp.setAttribute("pago_mensaje","Pedido inválido.");sp.setAttribute("pago_tipo","error");response.sendRedirect("../mis_pedidos_cliente.jsp");return;}
if(!"informar".equals(tipo)){response.sendRedirect("../pago_transferencia.jsp?idpedido="+idPedido);return;}
String referencia=request.getParameter("referencia");
Connection c=null;PreparedStatement ps=null;ResultSet rs=null;
try{
 if(referencia==null||referencia.trim().isEmpty())throw new Exception("Debes ingresar la referencia de la transferencia.");
 referencia=referencia.trim();if(referencia.length()>100)throw new Exception("La referencia es demasiado larga.");
 Class.forName("org.postgresql.Driver");c=com.mycompany.fletex1.util.ConexionDB.getConnection();c.setAutoCommit(false);
 // Bloqueamos el pedido y obtenemos el importe desde la BD: el cliente nunca decide el monto.
 ps=c.prepareStatement("SELECT p.precio_estimado,p.id_estado_pedido,p.fecha_fin_envio FROM pedidos p WHERE p.id_pedido=? AND p.id_cliente=? FOR UPDATE");ps.setInt(1,idPedido);ps.setInt(2,uid);rs=ps.executeQuery();if(!rs.next())throw new Exception("El pedido no existe o no pertenece a tu cuenta.");double total=rs.getDouble(1);int estadoPedido=rs.getInt(2);Timestamp fechaFin=rs.getTimestamp(3);rs.close();ps.close();
 if(estadoPedido!=8 || fechaFin==null)throw new Exception("La transferencia estará disponible cuando el chofer finalice la entrega.");
 if(total<=0)throw new Exception("El pedido no tiene un monto válido para pagar.");
 // Debe existir una cuenta activa de FLETEX antes de aceptar que el cliente informe una transferencia.
 ps=c.prepareStatement("SELECT id_cuenta FROM cuenta_bancaria_fletex WHERE activa=TRUE LIMIT 1");rs=ps.executeQuery();if(!rs.next())throw new Exception("FLETEX todavía no tiene una cuenta bancaria activa configurada.");rs.close();ps.close();
 // Buscamos el método por nombre para no depender exclusivamente de un ID fijo.
 int idMetodo=0;ps=c.prepareStatement("SELECT id_metodo_pago FROM metodos_pago WHERE UPPER(nombre_metodo) LIKE '%TRANSFERENCIA%' ORDER BY id_metodo_pago LIMIT 1");rs=ps.executeQuery();if(rs.next())idMetodo=rs.getInt(1);rs.close();ps.close();if(idMetodo==0)throw new Exception("No está configurado el método TRANSFERENCIA BANCARIA.");
 // Si ya existe, solo RECHAZADO puede volver a informarse. EN_VERIFICACION/CONFIRMADO no se duplican.
 String estadoExistente=null;ps=c.prepareStatement("SELECT estado FROM pagos WHERE id_pedido=? FOR UPDATE");ps.setInt(1,idPedido);rs=ps.executeQuery();if(rs.next())estadoExistente=rs.getString(1);rs.close();ps.close();
 if("CONFIRMADO".equals(estadoExistente))throw new Exception("Este pago ya fue confirmado.");
 if("EN_VERIFICACION".equals(estadoExistente))throw new Exception("Esta transferencia ya está en verificación.");
 double iva=Math.round(total/11.0);double montoComision=Math.round(total*0.30);double montoChofer=total-montoComision;
 if(estadoExistente==null){
   ps=c.prepareStatement("INSERT INTO pagos (id_pedido,id_cliente,id_metodo_pago,monto_total,monto_iva,porcentaje_comision,monto_comision,monto_chofer,estado,referencia_transferencia,fecha_informado) VALUES (?,?,?,?,?,30.00,?,?,'EN_VERIFICACION',?,CURRENT_TIMESTAMP)");
   ps.setInt(1,idPedido);ps.setInt(2,uid);ps.setInt(3,idMetodo);ps.setDouble(4,total);ps.setDouble(5,iva);ps.setDouble(6,montoComision);ps.setDouble(7,montoChofer);ps.setString(8,referencia);ps.executeUpdate();ps.close();
 }else{
   ps=c.prepareStatement("UPDATE pagos SET id_metodo_pago=?,monto_total=?,monto_iva=?,porcentaje_comision=30.00,monto_comision=?,monto_chofer=?,estado='EN_VERIFICACION',referencia_transferencia=?,fecha_informado=CURRENT_TIMESTAMP,fecha_confirmacion=NULL WHERE id_pedido=? AND id_cliente=? AND estado='RECHAZADO'");
   ps.setInt(1,idMetodo);ps.setDouble(2,total);ps.setDouble(3,iva);ps.setDouble(4,montoComision);ps.setDouble(5,montoChofer);ps.setString(6,referencia);ps.setInt(7,idPedido);ps.setInt(8,uid);if(ps.executeUpdate()!=1)throw new Exception("No se pudo volver a informar la transferencia.");ps.close();
 }
 c.commit();sp.setAttribute("pago_mensaje","Transferencia informada correctamente. Ahora está pendiente de verificación por FLETEX.");sp.setAttribute("pago_tipo","ok");
}catch(Exception e){try{if(c!=null)c.rollback();}catch(Exception x){}sp.setAttribute("pago_mensaje",e.getMessage()!=null?e.getMessage():"No se pudo informar la transferencia.");sp.setAttribute("pago_tipo","error");}
finally{try{if(rs!=null)rs.close();}catch(Exception x){}try{if(ps!=null)ps.close();}catch(Exception x){}try{if(c!=null)c.close();}catch(Exception x){}}
response.sendRedirect("../pago_transferencia.jsp?idpedido="+idPedido);
%>
