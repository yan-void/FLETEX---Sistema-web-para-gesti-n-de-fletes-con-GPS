<%@page contentType="application/pdf" pageEncoding="UTF-8"%>
<%@page import="net.sf.jasperreports.engine.*"%><%@page import="java.sql.*"%><%@page import="java.util.*"%><%@page import="java.io.*"%>
<%!
Integer ichEntero(String s){try{return (s==null||s.trim().isEmpty())?null:Integer.valueOf(s);}catch(Exception e){return null;}}
String ichTexto(String s){return (s==null||s.trim().isEmpty())?null:s.trim();}
String ichEtiqueta(Connection cn,String sql,Integer id,String defecto){if(id==null)return defecto;try{PreparedStatement ps=cn.prepareStatement(sql);ps.setInt(1,id);ResultSet rs=ps.executeQuery();String r=rs.next()?rs.getString(1):defecto;rs.close();ps.close();return r==null?defecto:r;}catch(Exception e){return defecto;}}
%>
<%
Connection cn=null;
try{
 request.setCharacterEncoding("UTF-8");
 HttpSession sc=request.getSession(false);
 if(sc==null||!"1".equals(String.valueOf(sc.getAttribute("logueado")))){response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(401);out.print("Debes iniciar sesión.");return;}
 boolean esAdmin=Boolean.TRUE.equals(sc.getAttribute("es_admin"));
 boolean esChofer=Boolean.TRUE.equals(sc.getAttribute("es_chofer"));
 String modo=sc.getAttribute("modo_actual")!=null?String.valueOf(sc.getAttribute("modo_actual")):"CLIENTE";
 if(esAdmin||!esChofer||!"CHOFER".equals(modo)){response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(403);out.print("Informe disponible únicamente en modo chofer.");return;}
 Integer idChofer=null;try{idChofer=Integer.valueOf(String.valueOf(sc.getAttribute("id_usuario")));}catch(Exception e){try{idChofer=Integer.valueOf(String.valueOf(sc.getAttribute("id")));}catch(Exception x){}}
 if(idChofer==null){response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(401);out.print("No se pudo identificar al chofer de la sesión.");return;}
 String tipo=ichTexto(request.getParameter("tipo")),ds=ichTexto(request.getParameter("desde")),hs=ichTexto(request.getParameter("hasta"));
 if(tipo==null||ds==null||hs==null){response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(400);out.print("Debes indicar fecha desde y fecha hasta.");return;}
 java.sql.Date desde=java.sql.Date.valueOf(ds),hasta=java.sql.Date.valueOf(hs);
 if(desde.after(hasta)){response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(400);out.print("La fecha desde no puede ser posterior a la fecha hasta.");return;}
 Class.forName("org.postgresql.Driver");cn=com.mycompany.fletex1.util.ConexionDB.getConnection();
 PreparedStatement pv=cn.prepareStatement("SELECT 1 FROM choferes WHERE id_chofer=?");pv.setInt(1,idChofer);ResultSet rv=pv.executeQuery();boolean choferValido=rv.next();rv.close();pv.close();
 if(!choferValido){response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(403);out.print("La cuenta no está registrada como chofer.");return;}
 Map<String,Object> pm=new HashMap<String,Object>();pm.put("LOGO_HORIZONTAL",application.getRealPath("/dist/img/fletex/fletex-horizontal.png"));pm.put("LOGO_ISOTIPO",application.getRealPath("/dist/img/fletex/fletex-isotipo.png"));pm.put("LOGO_PRINCIPAL",application.getRealPath("/dist/img/fletex/fletex-logo.png"));pm.put("DESDE",desde);pm.put("HASTA",hasta);pm.put("ID_CHOFER",idChofer);
 String nombreChofer=ichEtiqueta(cn,"SELECT nombre||' '||apellido FROM usuarios WHERE id_usuario=?",idChofer,"Chofer");pm.put("CHOFER_NOMBRE",nombreChofer);
 String archivo="",nombre="",sqlExiste="";List<Object> vals=new ArrayList<Object>();
 if("servicios".equals(tipo)){
   Integer estado=ichEntero(request.getParameter("estado")),vehiculo=ichEntero(request.getParameter("vehiculo")),origen=ichEntero(request.getParameter("origen")),destino=ichEntero(request.getParameter("destino"));
   pm.put("ESTADO",estado);pm.put("VEHICULO",vehiculo);pm.put("ORIGEN",origen);pm.put("DESTINO",destino);
   String ne=ichEtiqueta(cn,"SELECT nombre_estado FROM estados_pedido WHERE id_estado_pedido=?",estado,"Todos");
   String nv=ichEtiqueta(cn,"SELECT COALESCE(m.nombre_marca,'')||' '||COALESCE(md.nombre_modelo,'')||' - '||v.chapa FROM vehiculos v JOIN marcas_vehiculo m ON m.id_marca=v.id_marca JOIN modelos_vehiculo md ON md.id_modelo=v.id_modelo WHERE v.id_vehiculo=?",vehiculo,"Todos mis vehículos");
   String no=ichEtiqueta(cn,"SELECT nombre_ciudad FROM ciudades WHERE id_ciudad=?",origen,"Todas");
   String nd=ichEtiqueta(cn,"SELECT nombre_ciudad FROM ciudades WHERE id_ciudad=?",destino,"Todas");
   pm.put("FILTROS","Estado: "+ne+"   |   Vehículo: "+nv+"   |   Origen: "+no+"   |   Destino: "+nd);
   archivo="chofer_informe_servicios.jrxml";nombre="Fletex_Mis_Servicios_Chofer.pdf";
   sqlExiste="SELECT 1 FROM pedidos p WHERE p.id_chofer=? AND p.fecha_hora_envio::date BETWEEN ? AND ?";vals.add(idChofer);vals.add(desde);vals.add(hasta);
   if(estado!=null){sqlExiste+=" AND p.id_estado_pedido=?";vals.add(estado);}if(vehiculo!=null){sqlExiste+=" AND p.id_vehiculo=?";vals.add(vehiculo);}if(origen!=null){sqlExiste+=" AND p.origen_ciudad=?";vals.add(origen);}if(destino!=null){sqlExiste+=" AND p.destino_ciudad=?";vals.add(destino);}
 }else if("liquidaciones".equals(tipo)){
   String estadoLiq=ichTexto(request.getParameter("estado_liquidacion"));Integer vehiculo=ichEntero(request.getParameter("vehiculo"));
   if(estadoLiq!=null&&!"PENDIENTE".equals(estadoLiq)&&!"PAGADA".equals(estadoLiq)&&!"ANULADA".equals(estadoLiq))estadoLiq=null;
   pm.put("ESTADO_LIQUIDACION",estadoLiq);pm.put("VEHICULO",vehiculo);
   String nv=ichEtiqueta(cn,"SELECT COALESCE(m.nombre_marca,'')||' '||COALESCE(md.nombre_modelo,'')||' - '||v.chapa FROM vehiculos v JOIN marcas_vehiculo m ON m.id_marca=v.id_marca JOIN modelos_vehiculo md ON md.id_modelo=v.id_modelo WHERE v.id_vehiculo=?",vehiculo,"Todos mis vehículos");
   pm.put("FILTROS","Estado de liquidación: "+(estadoLiq==null?"Todas":estadoLiq)+"   |   Vehículo: "+nv);
   archivo="chofer_informe_liquidaciones.jrxml";nombre="Fletex_Mis_Liquidaciones.pdf";
   sqlExiste="SELECT 1 FROM liquidaciones_chofer l JOIN pedidos p ON p.id_pedido=l.id_pedido WHERE l.id_chofer=? AND COALESCE(p.fecha_fin_envio,p.fecha_hora_envio)::date BETWEEN ? AND ?";vals.add(idChofer);vals.add(desde);vals.add(hasta);
   if(estadoLiq!=null){sqlExiste+=" AND l.estado=?";vals.add(estadoLiq);}if(vehiculo!=null){sqlExiste+=" AND p.id_vehiculo=?";vals.add(vehiculo);}
 }else{response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(400);out.print("Tipo de informe no válido.");return;}
 sqlExiste+=" LIMIT 1";PreparedStatement pe=cn.prepareStatement(sqlExiste);for(int i=0;i<vals.size();i++){Object v=vals.get(i);if(v instanceof java.sql.Date)pe.setDate(i+1,(java.sql.Date)v);else if(v instanceof Integer)pe.setInt(i+1,(Integer)v);else pe.setString(i+1,String.valueOf(v));}ResultSet re=pe.executeQuery();boolean hay=re.next();re.close();pe.close();
 if(!hay){response.reset();response.setContentType("text/html;charset=UTF-8");out.print("<!doctype html><html><head><meta charset='UTF-8'><title>Sin resultados</title><style>body{font-family:Arial,sans-serif;background:#f4f5f7;margin:0;display:flex;align-items:center;justify-content:center;min-height:100vh}.box{background:#fff;border:1px solid #ddd;border-radius:18px;padding:36px 44px;text-align:center;box-shadow:0 10px 28px rgba(0,0,0,.09);max-width:520px;border-top:5px solid #ffc107}.mark{font-size:36px;color:#e5aa00}.box h2{margin:10px 0;color:#191919}.box p{color:#666;line-height:1.55}.brand{font-size:12px;font-weight:bold;color:#bd8c00;letter-spacing:.08em}</style></head><body><div class='box'><div class='brand'>FLETEX | MIS INFORMES DE CHOFER</div><div class='mark'>&#128269;</div><h2>Sin resultados encontrados</h2><p>No existen registros tuyos que coincidan con el periodo y los filtros seleccionados. Modifica los parámetros e intenta nuevamente.</p></div></body></html>");return;}
 JasperReport jr=com.mycompany.fletex1.util.ReporteJasperUtil.cargarOCompilar(application.getRealPath("/reportes/"+archivo));byte[] pdf=JasperRunManager.runReportToPdf(jr,pm,cn);response.reset();response.setContentType("application/pdf");response.setHeader("Content-Disposition","inline; filename="+nombre);response.setContentLength(pdf.length);OutputStream os=response.getOutputStream();os.write(pdf);os.flush();os.close();
}catch(Exception e){e.printStackTrace();try{response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(500);out.print("Error al generar informe: "+(e.getMessage()==null?e.toString():e.getMessage()));}catch(Exception x){}}
finally{try{if(cn!=null&&!cn.isClosed())cn.close();}catch(Exception e){}}
%>
