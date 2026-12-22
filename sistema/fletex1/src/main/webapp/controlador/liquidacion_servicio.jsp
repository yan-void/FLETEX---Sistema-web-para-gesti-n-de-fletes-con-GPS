<%@page contentType="application/pdf" pageEncoding="UTF-8"%>
<%@page import="net.sf.jasperreports.engine.*"%>
<%@page import="java.sql.*"%>
<%@page import="java.util.*"%>
<%@page import="java.io.*"%>
<%
Connection cn=null; PreparedStatement ps=null; ResultSet rs=null;
try {
    HttpSession sesion=request.getSession(false);
    if(sesion==null || sesion.getAttribute("id")==null){ response.reset(); response.setContentType("text/plain;charset=UTF-8"); response.setStatus(401); out.print("Debes iniciar sesion."); return; }
    if(Boolean.TRUE.equals(sesion.getAttribute("es_admin"))){ response.reset(); response.setContentType("text/plain;charset=UTF-8"); response.setStatus(403); out.print("La cuenta administradora no puede abrir liquidaciones como chofer."); return; }
    if(!Boolean.TRUE.equals(sesion.getAttribute("es_chofer")) || !"CHOFER".equals(String.valueOf(sesion.getAttribute("modo_actual")))){ response.reset(); response.setContentType("text/plain;charset=UTF-8"); response.setStatus(403); out.print("Debes estar en modo chofer para ver esta liquidacion."); return; }
    String pId=request.getParameter("idpedido");
    if(pId==null || pId.trim().isEmpty()){ response.reset(); response.setContentType("text/plain;charset=UTF-8"); response.setStatus(400); out.print("Falta el id del pedido."); return; }
    int idPedido=Integer.parseInt(pId); int idUsuario=Integer.parseInt(sesion.getAttribute("id").toString());
    Class.forName("org.postgresql.Driver");
    cn=com.mycompany.fletex1.util.ConexionDB.getConnection();
    ps=cn.prepareStatement("SELECT p.id_chofer,l.id_liquidacion FROM pedidos p JOIN liquidaciones_chofer l ON l.id_pedido=p.id_pedido AND l.id_chofer=p.id_chofer WHERE p.id_pedido=?");
    ps.setInt(1,idPedido); rs=ps.executeQuery();
    if(!rs.next()){ response.reset(); response.setContentType("text/plain;charset=UTF-8"); response.setStatus(404); out.print("La liquidacion de este envio aun no esta disponible."); return; }
    int idChofer=rs.getInt("id_chofer");
    if(idUsuario!=idChofer){ response.reset(); response.setContentType("text/plain;charset=UTF-8"); response.setStatus(403); out.print("Esta liquidacion pertenece exclusivamente al chofer del envio."); return; }
    rs.close(); rs=null; ps.close(); ps=null;
    JasperReport reporte=com.mycompany.fletex1.util.ReporteJasperUtil.cargarOCompilar(application.getRealPath("/reportes/liquidacion_servicio_chofer.jrxml"));
    Map<String,Object> params=new HashMap<String,Object>(); params.put("LOGO_HORIZONTAL",application.getRealPath("/dist/img/fletex/fletex-horizontal.png")); params.put("LOGO_ISOTIPO",application.getRealPath("/dist/img/fletex/fletex-isotipo.png")); params.put("LOGO_PRINCIPAL",application.getRealPath("/dist/img/fletex/fletex-logo.png")); params.put("ID_PEDIDO",idPedido); params.put("EMPRESA_NOMBRE","FLETEX");
    byte[] pdf=JasperRunManager.runReportToPdf(reporte,params,cn);
    response.reset(); response.setContentType("application/pdf"); response.setHeader("Content-Disposition","inline; filename=Fletex_Liquidacion_Envio_"+idPedido+".pdf"); response.setContentLength(pdf.length);
    OutputStream salida=response.getOutputStream(); salida.write(pdf); salida.flush(); salida.close();
} catch(Exception e){ e.printStackTrace(); try{ response.reset(); response.setContentType("text/plain;charset=UTF-8"); response.setStatus(500); out.print("Error al generar la liquidacion: "+(e.getMessage()==null?e.toString():e.getMessage())); }catch(Exception ignored){} }
finally { try{if(rs!=null)rs.close();}catch(Exception ignored){} try{if(ps!=null)ps.close();}catch(Exception ignored){} try{if(cn!=null&&!cn.isClosed())cn.close();}catch(Exception ignored){} }
%>
