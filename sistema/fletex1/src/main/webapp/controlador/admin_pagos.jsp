<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@page import="java.math.BigDecimal"%>
<%@page import="java.math.RoundingMode"%>
<%
request.setCharacterEncoding("UTF-8");
HttpSession s=request.getSession(false);
if(s==null || !"1".equals(String.valueOf(s.getAttribute("logueado"))) || !Boolean.TRUE.equals(s.getAttribute("es_admin"))){response.sendRedirect("../dashboard.jsp?acceso=denegado");return;}
Integer idPago=null;try{idPago=Integer.valueOf(request.getParameter("idpago"));}catch(Exception e){}
String accion=request.getParameter("accion");
if(idPago==null || !("confirmar".equals(accion)||"rechazar".equals(accion))){s.setAttribute("admin_pago_mensaje","Solicitud inválida.");s.setAttribute("admin_pago_tipo","error");response.sendRedirect("../admin_pagos.jsp");return;}
Connection c=null;PreparedStatement ps=null;ResultSet rs=null;
try{
 Class.forName("org.postgresql.Driver");
 c=com.mycompany.fletex1.util.ConexionDB.getConnection();
 c.setAutoCommit(false);

 // Bloquea el pago para impedir que dos confirmaciones trabajen sobre la misma operación.
 ps=c.prepareStatement(
   "SELECT pg.id_pago,pg.id_pedido,pg.id_cliente,pg.estado,pg.monto_total,pg.porcentaje_comision,pg.monto_comision,pg.monto_chofer,"+
   "p.id_chofer,p.id_estado_pedido,p.fecha_fin_envio " +
   "FROM pagos pg JOIN pedidos p ON p.id_pedido=pg.id_pedido WHERE pg.id_pago=? FOR UPDATE OF pg"
 );
 ps.setInt(1,idPago);rs=ps.executeQuery();if(!rs.next())throw new Exception("El pago no existe.");
 String estado=rs.getString("estado");int idPedido=rs.getInt("id_pedido");int idCliente=rs.getInt("id_cliente");
 Integer idChofer=(Integer)rs.getObject("id_chofer");int estadoPedido=rs.getInt("id_estado_pedido");Timestamp fechaFin=rs.getTimestamp("fecha_fin_envio");
 BigDecimal total=rs.getBigDecimal("monto_total"),porcentaje=rs.getBigDecimal("porcentaje_comision"),comision=rs.getBigDecimal("monto_comision"),montoChofer=rs.getBigDecimal("monto_chofer");
 rs.close();ps.close();rs=null;ps=null;
 if(!"EN_VERIFICACION".equals(estado))throw new Exception("Este pago ya no se encuentra en verificación.");

 if("confirmar".equals(accion)){
   if(idChofer==null)throw new Exception("El pedido no tiene un chofer asignado. No se puede generar la liquidación.");
   if(estadoPedido!=8 || fechaFin==null)throw new Exception("El chofer todavía no finalizó la entrega. No se puede confirmar el pago aún.");
   if(total==null || total.compareTo(BigDecimal.ZERO)<=0)throw new Exception("El pedido no posee un monto válido para facturar.");

   // La factura exige identificación del cliente.
   ps=c.prepareStatement("SELECT COALESCE(TRIM(documento),'') AS documento FROM usuarios WHERE id_usuario=?");
   ps.setInt(1,idCliente);rs=ps.executeQuery();if(!rs.next())throw new Exception("No se encontró el cliente del pago.");
   String documentoCliente=rs.getString("documento");rs.close();ps.close();rs=null;ps=null;
   if(documentoCliente.isEmpty())throw new Exception("El cliente debe registrar su documento antes de emitir la factura.");

   // Deben existir datos fiscales activos de FLETEX.
   ps=c.prepareStatement("SELECT id_datos_fiscales FROM datos_fiscales_fletex WHERE activo=true ORDER BY id_datos_fiscales DESC LIMIT 1");
   rs=ps.executeQuery();if(!rs.next())throw new Exception("No hay datos fiscales activos de FLETEX. Configúralos antes de confirmar el pago.");
   rs.close();ps.close();rs=null;ps=null;

   String numeroFactura=null;
   Integer idFactura=null;
   // Idempotencia: si por una migración ya existe factura para el pedido, no consume otro número.
   ps=c.prepareStatement("SELECT id_factura,numero_factura FROM facturas WHERE id_pedido=? AND estado='EMITIDA' ORDER BY id_factura DESC LIMIT 1");
   ps.setInt(1,idPedido);rs=ps.executeQuery();
   if(rs.next()){idFactura=rs.getInt("id_factura");numeroFactura=rs.getString("numero_factura");}
   rs.close();ps.close();rs=null;ps=null;

   if(idFactura==null){
     // Se bloquea el timbrado activo: esta fila funciona como contador seguro para la numeración correlativa.
     ps=c.prepareStatement(
       "SELECT id_timbrado,numero_timbrado,establecimiento,punto_expedicion,numero_inicial,numero_actual,numero_final " +
       "FROM timbrados WHERE activo=true AND CURRENT_DATE BETWEEN fecha_inicio AND fecha_fin " +
       "ORDER BY id_timbrado DESC LIMIT 1 FOR UPDATE"
     );
     rs=ps.executeQuery();if(!rs.next())throw new Exception("No existe un timbrado activo y vigente. Configura uno antes de confirmar el pago.");
     int idTimbrado=rs.getInt("id_timbrado");String establecimiento=rs.getString("establecimiento"),punto=rs.getString("punto_expedicion");
     int inicial=rs.getInt("numero_inicial"),actual=rs.getInt("numero_actual");Integer fin=(Integer)rs.getObject("numero_final");
     rs.close();ps.close();rs=null;ps=null;

     int siguiente=Math.max(inicial,actual+1);
     if(fin!=null && siguiente>fin)throw new Exception("El timbrado activo alcanzó su número final. Activa un nuevo timbrado.");
     numeroFactura=establecimiento+"-"+punto+"-"+String.format("%07d",siguiente);

     BigDecimal cero=new BigDecimal("0");
     BigDecimal iva10=total.divide(new BigDecimal("11"),0,RoundingMode.HALF_UP);

     ps=c.prepareStatement(
       "INSERT INTO facturas (id_pedido,id_cliente,id_pago,id_timbrado,numero_factura,fecha_emision,condicion_venta,"+
       "subtotal_exenta,subtotal_iva_5,subtotal_iva_10,iva_5,iva_10,total_iva,total,estado) " +
       "VALUES (?,?,?,?,?,CURRENT_TIMESTAMP,'CONTADO',?,?,?,?,?,?,?,'EMITIDA') RETURNING id_factura"
     );
     ps.setInt(1,idPedido);ps.setInt(2,idCliente);ps.setInt(3,idPago);ps.setInt(4,idTimbrado);ps.setString(5,numeroFactura);
     ps.setBigDecimal(6,cero);ps.setBigDecimal(7,cero);ps.setBigDecimal(8,total);ps.setBigDecimal(9,cero);ps.setBigDecimal(10,iva10);ps.setBigDecimal(11,iva10);ps.setBigDecimal(12,total);
     rs=ps.executeQuery();if(!rs.next())throw new Exception("No se pudo crear la factura.");idFactura=rs.getInt(1);rs.close();ps.close();rs=null;ps=null;

     // Copia el detalle histórico del pedido a la factura. Cantidad fiscal = 1 servicio por tipo de carga.
     ps=c.prepareStatement(
       "SELECT tc.nombre_carga,pdc.cantidad,COALESCE(pdc.descripciones,'') AS descripciones,COALESCE(pdc.precio_servicio,0) AS precio " +
       "FROM pedidos_detalle_carga pdc JOIN tipos_carga tc ON tc.id_tipo_carga=pdc.id_tipo_carga " +
       "WHERE pdc.id_pedido=? ORDER BY pdc.id_pedido_detalle_carga"
     );
     ps.setInt(1,idPedido);rs=ps.executeQuery();
     PreparedStatement psDetalle=c.prepareStatement("INSERT INTO factura_detalle (id_factura,cantidad,descripcion,precio,exenta,gravada_5,gravada_10) VALUES (?,1,?,?,?,?,?)");
     int detalles=0;
     while(rs.next()){
       String tipoCarga=rs.getString("nombre_carga");int cantidadDeclarada=rs.getInt("cantidad");String desc=rs.getString("descripciones");BigDecimal precio=rs.getBigDecimal("precio");
       if(precio==null)precio=BigDecimal.ZERO;
       String descripcion="Servicio de flete - "+tipoCarga+" | Carga declarada: "+cantidadDeclarada;
       if(desc!=null && !desc.trim().isEmpty())descripcion+=" | "+desc.trim();
       if(descripcion.length()>500)descripcion=descripcion.substring(0,500);
       psDetalle.setInt(1,idFactura);psDetalle.setString(2,descripcion);psDetalle.setBigDecimal(3,precio);psDetalle.setBigDecimal(4,cero);psDetalle.setBigDecimal(5,cero);psDetalle.setBigDecimal(6,precio);psDetalle.executeUpdate();
       detalles++;
     }
     rs.close();ps.close();psDetalle.close();rs=null;ps=null;
     if(detalles==0)throw new Exception("El pedido no tiene detalles de carga para generar la factura.");

     ps=c.prepareStatement("UPDATE timbrados SET numero_actual=? WHERE id_timbrado=?");ps.setInt(1,siguiente);ps.setInt(2,idTimbrado);if(ps.executeUpdate()!=1)throw new Exception("No se pudo actualizar la numeración del timbrado.");ps.close();ps=null;
   }

   // Si cualquier paso de facturación falla, estas actualizaciones también se revierten por la transacción.
   ps=c.prepareStatement("UPDATE pagos SET estado='CONFIRMADO',fecha_confirmacion=CURRENT_TIMESTAMP WHERE id_pago=? AND estado='EN_VERIFICACION'");ps.setInt(1,idPago);if(ps.executeUpdate()!=1)throw new Exception("No se pudo confirmar el pago.");ps.close();ps=null;
   ps=c.prepareStatement("UPDATE pedidos SET id_estado_pedido=6 WHERE id_pedido=? AND id_estado_pedido=8 AND fecha_fin_envio IS NOT NULL");ps.setInt(1,idPedido);if(ps.executeUpdate()!=1)throw new Exception("No se pudo marcar el pedido como PAGADO.");ps.close();ps=null;

   ps=c.prepareStatement("INSERT INTO liquidaciones_chofer (id_pago,id_pedido,id_chofer,monto_total_servicio,porcentaje_comision,monto_comision,monto_liquidar,estado) VALUES (?,?,?,?,?,?,?,'PENDIENTE') ON CONFLICT (id_pago) DO NOTHING");
   ps.setInt(1,idPago);ps.setInt(2,idPedido);ps.setInt(3,idChofer);ps.setBigDecimal(4,total);ps.setBigDecimal(5,porcentaje);ps.setBigDecimal(6,comision);ps.setBigDecimal(7,montoChofer);ps.executeUpdate();ps.close();ps=null;

   s.setAttribute("admin_pago_mensaje","Transferencia confirmada. Factura "+numeroFactura+" emitida y liquidación del 70% generada para el chofer.");s.setAttribute("admin_pago_tipo","ok");
 } else {
   ps=c.prepareStatement("UPDATE pagos SET estado='RECHAZADO',fecha_confirmacion=NULL WHERE id_pago=? AND estado='EN_VERIFICACION'");ps.setInt(1,idPago);if(ps.executeUpdate()!=1)throw new Exception("No se pudo rechazar el pago.");ps.close();ps=null;
   s.setAttribute("admin_pago_mensaje","Transferencia rechazada. El cliente podrá informar una nueva operación.");s.setAttribute("admin_pago_tipo","ok");
 }
 c.commit();
}catch(Exception e){try{if(c!=null)c.rollback();}catch(Exception x){}s.setAttribute("admin_pago_mensaje",e.getMessage()!=null?e.getMessage():"No se pudo procesar el pago.");s.setAttribute("admin_pago_tipo","error");}
finally{try{if(rs!=null)rs.close();}catch(Exception x){}try{if(ps!=null)ps.close();}catch(Exception x){}try{if(c!=null)c.close();}catch(Exception x){}}
response.sendRedirect("../admin_pagos.jsp?estado=EN_VERIFICACION");
%>
