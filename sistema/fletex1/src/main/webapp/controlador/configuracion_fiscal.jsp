<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%
request.setCharacterEncoding("UTF-8");
HttpSession s=request.getSession(false);
if(s==null || !"1".equals(String.valueOf(s.getAttribute("logueado"))) || !Boolean.TRUE.equals(s.getAttribute("es_admin"))){response.sendRedirect("../dashboard.jsp?acceso=denegado");return;}
String tipo=request.getParameter("tipo");
Connection c=null;PreparedStatement ps=null;ResultSet rs=null;
try{
 Class.forName("org.postgresql.Driver");c=com.mycompany.fletex1.util.ConexionDB.getConnection();c.setAutoCommit(false);
 if("guardar_datos".equals(tipo)){
   String razon=request.getParameter("razon_social"),fantasia=request.getParameter("nombre_fantasia"),ruc=request.getParameter("ruc"),actividad=request.getParameter("actividad_economica"),direccion=request.getParameter("direccion"),ciudad=request.getParameter("ciudad"),telefono=request.getParameter("telefono"),correo=request.getParameter("correo");
   razon=razon==null?"":razon.trim();ruc=ruc==null?"":ruc.trim();
   if(razon.isEmpty()||ruc.isEmpty())throw new Exception("La razón social y el RUC de FLETEX son obligatorios.");
   Integer id=null;try{id=Integer.valueOf(request.getParameter("id_datos"));}catch(Exception ignore){}
   if(id!=null&&id>0){
     ps=c.prepareStatement("UPDATE datos_fiscales_fletex SET razon_social=?,nombre_fantasia=?,ruc=?,actividad_economica=?,direccion=?,ciudad=?,telefono=?,correo=?,activo=true WHERE id_datos_fiscales=?");
     ps.setString(1,razon);ps.setString(2,fantasia==null?null:fantasia.trim());ps.setString(3,ruc);ps.setString(4,actividad==null?null:actividad.trim());ps.setString(5,direccion==null?null:direccion.trim());ps.setString(6,ciudad==null?null:ciudad.trim());ps.setString(7,telefono==null?null:telefono.trim());ps.setString(8,correo==null?null:correo.trim());ps.setInt(9,id);
     if(ps.executeUpdate()!=1)throw new Exception("No se encontraron los datos fiscales a modificar.");ps.close();
   }else{
     ps=c.prepareStatement("UPDATE datos_fiscales_fletex SET activo=false WHERE activo=true");ps.executeUpdate();ps.close();
     ps=c.prepareStatement("INSERT INTO datos_fiscales_fletex(razon_social,nombre_fantasia,ruc,actividad_economica,direccion,ciudad,telefono,correo,activo) VALUES(?,?,?,?,?,?,?,?,true)");
     ps.setString(1,razon);ps.setString(2,fantasia==null?null:fantasia.trim());ps.setString(3,ruc);ps.setString(4,actividad==null?null:actividad.trim());ps.setString(5,direccion==null?null:direccion.trim());ps.setString(6,ciudad==null?null:ciudad.trim());ps.setString(7,telefono==null?null:telefono.trim());ps.setString(8,correo==null?null:correo.trim());ps.executeUpdate();ps.close();
   }
   c.commit();s.setAttribute("fiscal_mensaje","Datos fiscales de FLETEX guardados correctamente.");s.setAttribute("fiscal_tipo","ok");
 }
 else if("crear_timbrado".equals(tipo)){
   String numero=request.getParameter("numero_timbrado"),fi=request.getParameter("fecha_inicio"),ff=request.getParameter("fecha_fin"),est=request.getParameter("establecimiento"),pto=request.getParameter("punto_expedicion");
   numero=numero==null?"":numero.trim();est=est==null?"":est.trim();pto=pto==null?"":pto.trim();
   if(numero.isEmpty()||fi==null||fi.isEmpty()||ff==null||ff.isEmpty()||!est.matches("\\d{3}")||!pto.matches("\\d{3}"))throw new Exception("Completa correctamente los datos del timbrado. Establecimiento y punto de expedición deben tener 3 dígitos.");
   java.sql.Date desde=java.sql.Date.valueOf(fi),hasta=java.sql.Date.valueOf(ff);if(hasta.before(desde))throw new Exception("La fecha fin de vigencia no puede ser anterior a la fecha de inicio.");
   int inicial=Integer.parseInt(request.getParameter("numero_inicial"));if(inicial<1)throw new Exception("El número inicial debe ser mayor a cero.");
   Integer fin=null;String nf=request.getParameter("numero_final");if(nf!=null&&!nf.trim().isEmpty()){fin=Integer.valueOf(nf.trim());if(fin<inicial)throw new Exception("El número final no puede ser menor al número inicial.");}
   boolean activo="1".equals(request.getParameter("activo"));
   ps=c.prepareStatement("SELECT 1 FROM timbrados WHERE numero_timbrado=? AND establecimiento=? AND punto_expedicion=? LIMIT 1");ps.setString(1,numero);ps.setString(2,est);ps.setString(3,pto);rs=ps.executeQuery();if(rs.next())throw new Exception("Ese timbrado ya está registrado para el mismo establecimiento y punto de expedición.");rs.close();ps.close();rs=null;ps=null;
   if(activo){ps=c.prepareStatement("SELECT CASE WHEN CURRENT_DATE BETWEEN ? AND ? THEN true ELSE false END");ps.setDate(1,desde);ps.setDate(2,hasta);rs=ps.executeQuery();rs.next();if(!rs.getBoolean(1))throw new Exception("Solo puedes activar un timbrado cuya vigencia incluya la fecha actual.");rs.close();ps.close();rs=null;ps=null;ps=c.prepareStatement("UPDATE timbrados SET activo=false WHERE activo=true");ps.executeUpdate();ps.close();}
   ps=c.prepareStatement("INSERT INTO timbrados(numero_timbrado,fecha_inicio,fecha_fin,establecimiento,punto_expedicion,numero_inicial,numero_actual,numero_final,activo) VALUES(?,?,?,?,?,?,?,?,?)");
   ps.setString(1,numero);ps.setDate(2,desde);ps.setDate(3,hasta);ps.setString(4,est);ps.setString(5,pto);ps.setInt(6,inicial);ps.setInt(7,inicial-1);if(fin==null)ps.setNull(8,Types.INTEGER);else ps.setInt(8,fin);ps.setBoolean(9,activo);ps.executeUpdate();
   c.commit();s.setAttribute("fiscal_mensaje","Timbrado registrado correctamente"+(activo?" y establecido como activo.":"."));s.setAttribute("fiscal_tipo","ok");
 }
 else if("activar_timbrado".equals(tipo)){
   int id=Integer.parseInt(request.getParameter("id_timbrado"));
   ps=c.prepareStatement("SELECT fecha_inicio,fecha_fin,numero_actual,numero_final FROM timbrados WHERE id_timbrado=? FOR UPDATE");ps.setInt(1,id);rs=ps.executeQuery();if(!rs.next())throw new Exception("El timbrado no existe.");java.sql.Date fi=rs.getDate("fecha_inicio"),ff=rs.getDate("fecha_fin");int actual=rs.getInt("numero_actual");Integer fin=(Integer)rs.getObject("numero_final");rs.close();ps.close();rs=null;ps=null;
   ps=c.prepareStatement("SELECT CASE WHEN CURRENT_DATE BETWEEN ? AND ? THEN true ELSE false END");ps.setDate(1,fi);ps.setDate(2,ff);rs=ps.executeQuery();rs.next();if(!rs.getBoolean(1))throw new Exception("No puedes activar un timbrado fuera de su periodo de vigencia.");rs.close();ps.close();rs=null;ps=null;if(fin!=null&&actual>=fin)throw new Exception("Este timbrado ya alcanzó su número final.");
   ps=c.prepareStatement("UPDATE timbrados SET activo=false WHERE activo=true");ps.executeUpdate();ps.close();ps=c.prepareStatement("UPDATE timbrados SET activo=true WHERE id_timbrado=?");ps.setInt(1,id);ps.executeUpdate();
   c.commit();s.setAttribute("fiscal_mensaje","Timbrado activado correctamente. Los demás quedaron inactivos.");s.setAttribute("fiscal_tipo","ok");
 }
 else if("desactivar_timbrado".equals(tipo)){
   int id=Integer.parseInt(request.getParameter("id_timbrado"));ps=c.prepareStatement("UPDATE timbrados SET activo=false WHERE id_timbrado=?");ps.setInt(1,id);ps.executeUpdate();c.commit();s.setAttribute("fiscal_mensaje","Timbrado desactivado. No se podrán emitir nuevas facturas hasta activar uno vigente.");s.setAttribute("fiscal_tipo","ok");
 }
 else throw new Exception("Operación no válida.");
}catch(Exception e){try{if(c!=null)c.rollback();}catch(Exception ignore){}s.setAttribute("fiscal_mensaje",e.getMessage()!=null?e.getMessage():"No se pudo guardar la configuración fiscal.");s.setAttribute("fiscal_tipo","error");}
finally{try{if(rs!=null)rs.close();}catch(Exception e){}try{if(ps!=null)ps.close();}catch(Exception e){}try{if(c!=null)c.close();}catch(Exception e){}}
response.sendRedirect("../configuracion_fiscal.jsp");
%>
