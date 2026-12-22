<%@page contentType="application/pdf" pageEncoding="UTF-8"%>
<%@page import="net.sf.jasperreports.engine.*"%><%@page import="java.sql.*"%><%@page import="java.util.*"%><%@page import="java.io.*"%>
<%!
Integer icEntero(String s){try{return (s==null||s.trim().isEmpty())?null:Integer.valueOf(s);}catch(Exception e){return null;}}
String icTexto(String s){return (s==null||s.trim().isEmpty())?null:s.trim();}
String icEtiqueta(Connection cn,String sql,Integer id,String defecto){if(id==null)return defecto;try{PreparedStatement ps=cn.prepareStatement(sql);ps.setInt(1,id);ResultSet rs=ps.executeQuery();String r=rs.next()?rs.getString(1):defecto;rs.close();ps.close();return r==null?defecto:r;}catch(Exception e){return defecto;}}
%>
<%
Connection cn=null;
try{
 request.setCharacterEncoding("UTF-8");
 HttpSession sc=request.getSession(false);
 if(sc==null||!"1".equals(String.valueOf(sc.getAttribute("logueado")))){response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(401);out.print("Debes iniciar sesión.");return;}
 if(Boolean.TRUE.equals(sc.getAttribute("es_admin")) || "CHOFER".equals(String.valueOf(sc.getAttribute("modo_actual")))){response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(403);out.print("Informe disponible únicamente en modo cliente.");return;}
 Integer idCliente=null;try{idCliente=Integer.valueOf(String.valueOf(sc.getAttribute("id_usuario")));}catch(Exception e){try{idCliente=Integer.valueOf(String.valueOf(sc.getAttribute("id")));}catch(Exception x){}}
 if(idCliente==null){response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(401);out.print("No se pudo identificar al cliente de la sesión.");return;}
 String tipo=icTexto(request.getParameter("tipo")),ds=icTexto(request.getParameter("desde")),hs=icTexto(request.getParameter("hasta"));
 if(tipo==null||ds==null||hs==null){response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(400);out.print("Debes indicar fecha desde y fecha hasta.");return;}
 java.sql.Date desde=java.sql.Date.valueOf(ds),hasta=java.sql.Date.valueOf(hs);
 if(desde.after(hasta)){response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(400);out.print("La fecha desde no puede ser posterior a la fecha hasta.");return;}
 Class.forName("org.postgresql.Driver");cn=com.mycompany.fletex1.util.ConexionDB.getConnection();
 Map<String,Object> pm=new HashMap<String,Object>();pm.put("LOGO_HORIZONTAL",application.getRealPath("/dist/img/fletex/fletex-horizontal.png"));pm.put("LOGO_ISOTIPO",application.getRealPath("/dist/img/fletex/fletex-isotipo.png"));pm.put("LOGO_PRINCIPAL",application.getRealPath("/dist/img/fletex/fletex-logo.png"));pm.put("DESDE",desde);pm.put("HASTA",hasta);pm.put("ID_CLIENTE",idCliente);
 String nombreCliente=icEtiqueta(cn,"SELECT nombre||' '||apellido FROM usuarios WHERE id_usuario=?",idCliente,"Cliente");pm.put("CLIENTE_NOMBRE",nombreCliente);
 String archivo="",nombre="",sqlExiste="";List<Object> vals=new ArrayList<Object>();
 if("pedidos".equals(tipo)){
   Integer estado=icEntero(request.getParameter("estado")),origen=icEntero(request.getParameter("origen")),destino=icEntero(request.getParameter("destino"));
   pm.put("ESTADO",estado);pm.put("ORIGEN",origen);pm.put("DESTINO",destino);
   String ne=icEtiqueta(cn,"SELECT nombre_estado FROM estados_pedido WHERE id_estado_pedido=?",estado,"Todos");
   String no=icEtiqueta(cn,"SELECT nombre_ciudad FROM ciudades WHERE id_ciudad=?",origen,"Todas");
   String nd=icEtiqueta(cn,"SELECT nombre_ciudad FROM ciudades WHERE id_ciudad=?",destino,"Todas");
   pm.put("FILTROS","Estado: "+ne+"   |   Origen: "+no+"   |   Destino: "+nd);
   archivo="cliente_informe_pedidos.jrxml";nombre="Fletex_Mis_Pedidos.pdf";
   sqlExiste="SELECT 1 FROM pedidos p WHERE p.id_cliente=? AND p.fecha_hora_envio::date BETWEEN ? AND ?";vals.add(idCliente);vals.add(desde);vals.add(hasta);
   if(estado!=null){sqlExiste+=" AND p.id_estado_pedido=?";vals.add(estado);}if(origen!=null){sqlExiste+=" AND p.origen_ciudad=?";vals.add(origen);}if(destino!=null){sqlExiste+=" AND p.destino_ciudad=?";vals.add(destino);}
 }else if("gastos".equals(tipo)){
   String estadoPago=icTexto(request.getParameter("estado_pago"));pm.put("ESTADO_PAGO",estadoPago);pm.put("FILTROS","Estado del pago: "+(estadoPago==null?"Todos":estadoPago.replace('_',' ')));
   archivo="cliente_informe_gastos.jrxml";nombre="Fletex_Mis_Gastos.pdf";
   sqlExiste="SELECT 1 FROM pagos pg WHERE pg.id_cliente=? AND COALESCE(pg.fecha_confirmacion,pg.fecha_informado,pg.fecha_creacion)::date BETWEEN ? AND ?";vals.add(idCliente);vals.add(desde);vals.add(hasta);if(estadoPago!=null){sqlExiste+=" AND pg.estado=?";vals.add(estadoPago);}
 }else{response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(400);out.print("Tipo de informe no válido.");return;}
 sqlExiste+=" LIMIT 1";PreparedStatement pe=cn.prepareStatement(sqlExiste);for(int i=0;i<vals.size();i++){Object v=vals.get(i);if(v instanceof java.sql.Date)pe.setDate(i+1,(java.sql.Date)v);else if(v instanceof Integer)pe.setInt(i+1,(Integer)v);else pe.setString(i+1,String.valueOf(v));}ResultSet re=pe.executeQuery();boolean hay=re.next();re.close();pe.close();
 if(!hay){response.reset();response.setContentType("text/html;charset=UTF-8");out.print("<!doctype html><html><head><meta charset='UTF-8'><title>Sin resultados</title><style>body{font-family:Arial,sans-serif;background:#f4f5f7;margin:0;display:flex;align-items:center;justify-content:center;min-height:100vh}.box{background:#fff;border:1px solid #ddd;border-radius:18px;padding:36px 44px;text-align:center;box-shadow:0 10px 28px rgba(0,0,0,.09);max-width:500px;border-top:5px solid #ffc107}.mark{font-size:36px;color:#e5aa00}.box h2{margin:10px 0;color:#191919}.box p{color:#666;line-height:1.55}.brand{font-size:12px;font-weight:bold;color:#bd8c00;letter-spacing:.08em}</style></head><body><div class='box'><div class='brand'>FLETEX | MIS INFORMES</div><div class='mark'>&#128269;</div><h2>Sin resultados encontrados</h2><p>No existen registros tuyos que coincidan con el periodo y los filtros seleccionados. Modifica los parámetros e intenta nuevamente.</p></div></body></html>");return;}
 JasperReport jr=com.mycompany.fletex1.util.ReporteJasperUtil.cargarOCompilar(application.getRealPath("/reportes/"+archivo));byte[] pdf=JasperRunManager.runReportToPdf(jr,pm,cn);response.reset();response.setContentType("application/pdf");response.setHeader("Content-Disposition","inline; filename="+nombre);response.setContentLength(pdf.length);OutputStream os=response.getOutputStream();os.write(pdf);os.flush();os.close();
}catch(Exception e){e.printStackTrace();try{response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(500);out.print("Error al generar informe: "+(e.getMessage()==null?e.toString():e.getMessage()));}catch(Exception x){}}
finally{try{if(cn!=null&&!cn.isClosed())cn.close();}catch(Exception e){}}
%>
