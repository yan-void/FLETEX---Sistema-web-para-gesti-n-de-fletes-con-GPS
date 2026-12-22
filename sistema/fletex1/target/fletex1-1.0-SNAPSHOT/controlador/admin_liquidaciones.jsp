<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%
request.setCharacterEncoding("UTF-8");
HttpSession s=request.getSession(false);
if(s==null || !"1".equals(String.valueOf(s.getAttribute("logueado"))) || !Boolean.TRUE.equals(s.getAttribute("es_admin"))){response.sendRedirect("../dashboard.jsp?acceso=denegado");return;}
Integer id=null;try{id=Integer.valueOf(request.getParameter("idliquidacion"));}catch(Exception e){}
String ref=request.getParameter("referencia");if(ref!=null)ref=ref.trim();
if(id==null || ref==null || ref.isEmpty() || ref.length()>100){s.setAttribute("admin_liq_mensaje","Debes indicar un N.º de operación válido.");s.setAttribute("admin_liq_tipo","error");response.sendRedirect("../admin_liquidaciones.jsp");return;}
Connection c=null;PreparedStatement ps=null;ResultSet rs=null;
try{Class.forName("org.postgresql.Driver");c=com.mycompany.fletex1.util.ConexionDB.getConnection();c.setAutoCommit(false);
 ps=c.prepareStatement("SELECT l.id_liquidacion,l.estado,l.id_chofer,l.monto_liquidar,cb.id_cuenta FROM liquidaciones_chofer l LEFT JOIN cuentas_bancarias_chofer cb ON cb.id_chofer=l.id_chofer WHERE l.id_liquidacion=? FOR UPDATE OF l");ps.setInt(1,id);rs=ps.executeQuery();if(!rs.next())throw new Exception("La liquidación no existe.");
 String estado=rs.getString("estado");Object cuenta=rs.getObject("id_cuenta");rs.close();ps.close();rs=null;ps=null;
 if(!"PENDIENTE".equals(estado))throw new Exception("Esta liquidación ya no está pendiente.");
 if(cuenta==null)throw new Exception("El chofer todavía no registró una cuenta bancaria.");
 ps=c.prepareStatement("UPDATE liquidaciones_chofer SET estado='PAGADA',referencia_transferencia=?,fecha_pago=CURRENT_TIMESTAMP WHERE id_liquidacion=? AND estado='PENDIENTE'");ps.setString(1,ref);ps.setInt(2,id);if(ps.executeUpdate()!=1)throw new Exception("No se pudo registrar la transferencia.");
 c.commit();s.setAttribute("admin_liq_mensaje","Liquidación marcada como PAGADA. La referencia de la transferencia quedó registrada.");s.setAttribute("admin_liq_tipo","ok");
}catch(Exception e){try{if(c!=null)c.rollback();}catch(Exception x){}s.setAttribute("admin_liq_mensaje",e.getMessage()!=null?e.getMessage():"No se pudo procesar la liquidación.");s.setAttribute("admin_liq_tipo","error");}
finally{try{if(rs!=null)rs.close();}catch(Exception x){}try{if(ps!=null)ps.close();}catch(Exception x){}try{if(c!=null)c.close();}catch(Exception x){}}
response.sendRedirect("../admin_liquidaciones.jsp?estado=PENDIENTE");
%>
