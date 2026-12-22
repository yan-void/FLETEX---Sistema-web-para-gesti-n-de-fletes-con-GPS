<%@page contentType="application/json; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="org.json.JSONObject"%><%@page import="org.json.JSONArray"%>
<%@ include file="conexion.jsp" %>
<%
request.setCharacterEncoding("UTF-8");
JSONObject outJson=new JSONObject();
HttpSession s=request.getSession(false);
if(s==null || !"1".equals(String.valueOf(s.getAttribute("logueado")))){outJson.put("ok",false);outJson.put("mensaje","Sesión no válida.");out.print(outJson);if(conn!=null)try{conn.close();}catch(Exception e){}return;}
boolean admin=Boolean.TRUE.equals(s.getAttribute("es_admin"));
boolean chofer=Boolean.TRUE.equals(s.getAttribute("es_chofer"));
String modo=String.valueOf(s.getAttribute("modo_actual"));
if(admin || !chofer || !"CHOFER".equals(modo)){outJson.put("ok",false);outJson.put("mensaje",admin?"La cuenta administradora no puede realizar operaciones de chofer.":"Debes estar en modo chofer.");out.print(outJson);if(conn!=null)try{conn.close();}catch(Exception e){}return;}
int idUsuario=Integer.parseInt(String.valueOf(s.getAttribute("id")));
String tipo=request.getParameter("tipo");
PreparedStatement ps=null;ResultSet rs=null;
try{
 if("catalogos".equals(tipo)){
   JSONArray marcas=new JSONArray(),colores=new JSONArray(),tipos=new JSONArray(),cargas=new JSONArray();
   ps=conn.prepareStatement("SELECT id_marca,nombre_marca FROM marcas_vehiculo ORDER BY nombre_marca");rs=ps.executeQuery();while(rs.next()){JSONObject o=new JSONObject();o.put("id",rs.getInt(1));o.put("nombre",rs.getString(2));marcas.put(o);}rs.close();ps.close();
   ps=conn.prepareStatement("SELECT id_color,nombre_color FROM colores_vehiculo ORDER BY nombre_color");rs=ps.executeQuery();while(rs.next()){JSONObject o=new JSONObject();o.put("id",rs.getInt(1));o.put("nombre",rs.getString(2));colores.put(o);}rs.close();ps.close();
   ps=conn.prepareStatement("SELECT id_tipo_vehiculo,nombre_tipo FROM tipos_vehiculo ORDER BY nombre_tipo");rs=ps.executeQuery();while(rs.next()){JSONObject o=new JSONObject();o.put("id",rs.getInt(1));o.put("nombre",rs.getString(2));tipos.put(o);}rs.close();ps.close(); ps=conn.prepareStatement("SELECT id_tipo_carga,nombre_carga FROM tipos_carga ORDER BY nombre_carga");rs=ps.executeQuery();while(rs.next()){JSONObject o=new JSONObject();o.put("id",rs.getInt(1));o.put("nombre",rs.getString(2));cargas.put(o);} outJson.put("ok",true);outJson.put("marcas",marcas);outJson.put("colores",colores);outJson.put("tipos",tipos);outJson.put("cargas",cargas);
 } else if("modelos".equals(tipo)){
   JSONArray arr=new JSONArray(); int idMarca=Integer.parseInt(request.getParameter("id_marca")); ps=conn.prepareStatement("SELECT id_modelo,nombre_modelo FROM modelos_vehiculo WHERE id_marca=? ORDER BY nombre_modelo");ps.setInt(1,idMarca);rs=ps.executeQuery();while(rs.next()){JSONObject o=new JSONObject();o.put("id",rs.getInt(1));o.put("nombre",rs.getString(2));arr.put(o);}outJson.put("ok",true);outJson.put("modelos",arr);
 } else if("listar".equals(tipo)){
   JSONArray arr=new JSONArray(); ps=conn.prepareStatement("SELECT v.id_vehiculo,v.chapa,v.capacidad_carga,m.nombre_marca,md.nombre_modelo,tv.nombre_tipo, COALESCE(string_agg(tc.nombre_carga, ', ' ORDER BY tc.nombre_carga),'') AS cargas, COALESCE(string_agg(tc.id_tipo_carga::text, ',' ORDER BY tc.id_tipo_carga),'') AS carga_ids FROM vehiculos v JOIN marcas_vehiculo m ON m.id_marca=v.id_marca JOIN modelos_vehiculo md ON md.id_modelo=v.id_modelo JOIN tipos_vehiculo tv ON tv.id_tipo_vehiculo=v.id_tipo_vehiculo LEFT JOIN vehiculo_tipos_carga vtc ON vtc.id_vehiculo=v.id_vehiculo LEFT JOIN tipos_carga tc ON tc.id_tipo_carga=vtc.id_tipo_carga WHERE v.id_chofer=? GROUP BY v.id_vehiculo,v.chapa,v.capacidad_carga,m.nombre_marca,md.nombre_modelo,tv.nombre_tipo ORDER BY v.id_vehiculo DESC");ps.setInt(1,idUsuario);rs=ps.executeQuery();while(rs.next()){JSONObject o=new JSONObject();o.put("id",rs.getInt(1));o.put("chapa",rs.getString(2));o.put("capacidad",rs.getDouble(3));o.put("marca",rs.getString(4));o.put("modelo",rs.getString(5));o.put("tipo",rs.getString(6));o.put("cargas",rs.getString(7));o.put("carga_ids",rs.getString(8));arr.put(o);}outJson.put("ok",true);outJson.put("vehiculos",arr);
 } else if("guardar_cargas".equals(tipo)){
   int idVeh=Integer.parseInt(request.getParameter("id_vehiculo")); String[] cs=request.getParameterValues("tipos_carga");
   if(cs==null||cs.length==0){outJson.put("ok",false);outJson.put("mensaje","Selecciona al menos un tipo de carga.");}
   else {conn.setAutoCommit(false);ps=conn.prepareStatement("SELECT 1 FROM vehiculos WHERE id_vehiculo=? AND id_chofer=? FOR UPDATE");ps.setInt(1,idVeh);ps.setInt(2,idUsuario);rs=ps.executeQuery();if(!rs.next()){conn.rollback();conn.setAutoCommit(true);outJson.put("ok",false);outJson.put("mensaje","Vehículo no encontrado.");}else{rs.close();ps.close();ps=conn.prepareStatement("DELETE FROM vehiculo_tipos_carga WHERE id_vehiculo=?");ps.setInt(1,idVeh);ps.executeUpdate();ps.close();ps=conn.prepareStatement("INSERT INTO vehiculo_tipos_carga(id_vehiculo,id_tipo_carga) VALUES(?,?)");for(String c:cs){ps.setInt(1,idVeh);ps.setInt(2,Integer.parseInt(c));ps.addBatch();}ps.executeBatch();conn.commit();conn.setAutoCommit(true);outJson.put("ok",true);outJson.put("mensaje","Tipos de carga actualizados correctamente.");}}
 } else if("guardar".equals(tipo)){
   ps=conn.prepareStatement("SELECT 1 FROM choferes WHERE id_chofer=?");ps.setInt(1,idUsuario);rs=ps.executeQuery();if(!rs.next()){outJson.put("ok",false);outJson.put("mensaje","Tu cuenta no tiene ficha de chofer. Regístrala antes de agregar un vehículo.");}else{rs.close();ps.close();
    String chapa=request.getParameter("chapa").trim();String cv=request.getParameter("cedula_verde").trim();
    ps=conn.prepareStatement("SELECT 1 FROM vehiculos WHERE chapa=? OR cedula_verde=?");ps.setString(1,chapa);ps.setString(2,cv);rs=ps.executeQuery();if(rs.next()){outJson.put("ok",false);outJson.put("mensaje","La chapa o la cédula verde ya está registrada.");}else{rs.close();ps.close();
      String[] cargasSel=request.getParameterValues("tipos_carga"); if(cargasSel==null || cargasSel.length==0){outJson.put("ok",false);outJson.put("mensaje","Selecciona al menos un tipo de carga.");}else{
      conn.setAutoCommit(false);
      ps=conn.prepareStatement("INSERT INTO vehiculos(id_chofer,id_marca,id_modelo,id_color,id_tipo_vehiculo,chapa,cedula_verde,capacidad_carga) VALUES(?,?,?,?,?,?,?,?) RETURNING id_vehiculo");
      ps.setInt(1,idUsuario);ps.setInt(2,Integer.parseInt(request.getParameter("id_marca")));ps.setInt(3,Integer.parseInt(request.getParameter("id_modelo")));ps.setInt(4,Integer.parseInt(request.getParameter("id_color")));ps.setInt(5,Integer.parseInt(request.getParameter("id_tipo_vehiculo")));ps.setString(6,chapa);ps.setString(7,cv);ps.setDouble(8,Double.parseDouble(request.getParameter("capacidad_carga")));rs=ps.executeQuery();rs.next();int nuevoVehiculo=rs.getInt(1);rs.close();ps.close();
      ps=conn.prepareStatement("INSERT INTO vehiculo_tipos_carga(id_vehiculo,id_tipo_carga) VALUES(?,?)"); for(String c:cargasSel){ps.setInt(1,nuevoVehiculo);ps.setInt(2,Integer.parseInt(c));ps.addBatch();}ps.executeBatch();conn.commit();conn.setAutoCommit(true);outJson.put("ok",true);outJson.put("mensaje","Vehículo registrado correctamente con sus tipos de carga.");}
    }}
 } else {outJson.put("ok",false);outJson.put("mensaje","Operación no válida.");}
}catch(Exception e){try{if(conn!=null&&!conn.getAutoCommit()){conn.rollback();conn.setAutoCommit(true);}}catch(Exception x){}outJson.put("ok",false);outJson.put("mensaje","Error: "+e.getMessage());}
finally{try{if(rs!=null)rs.close();}catch(Exception e){}try{if(ps!=null)ps.close();}catch(Exception e){}try{if(conn!=null&&!conn.isClosed())conn.close();}catch(Exception e){}}
out.print(outJson.toString());
%>