<%@page contentType="application/json; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="org.json.JSONArray"%>
<%@page import="org.json.JSONObject"%>
<%@page import="java.sql.*"%>
<%
// Control de acceso para operaciones administrativas.
HttpSession seguridadAdmin = request.getSession(false);
if (seguridadAdmin == null || !"1".equals(String.valueOf(seguridadAdmin.getAttribute("logueado"))) || !Boolean.TRUE.equals(seguridadAdmin.getAttribute("es_admin"))) {
    response.setStatus(seguridadAdmin == null ? 401 : 403);
    out.print("{\"error\":\"Acceso administrativo no autorizado.\"}");
    return;
}
%>
<%@ include file="conexion.jsp" %>
<%
request.setCharacterEncoding("UTF-8"); response.setCharacterEncoding("UTF-8");
response.setHeader("Cache-Control","no-cache, no-store, must-revalidate"); response.setHeader("Pragma","no-cache"); response.setDateHeader("Expires",0);
String tipoop=request.getParameter("tipo"); PreparedStatement pstmt=null; ResultSet rs=null;
try{
 if("listar".equals(tipoop)){
   JSONArray arr=new JSONArray();
   pstmt=conn.prepareStatement("SELECT id_usuario,nombre,apellido,email,telefono,documento,es_chofer,es_admin,puntuacion,fecha_registro FROM usuarios ORDER BY id_usuario DESC");rs=pstmt.executeQuery();
   while(rs.next()){
     JSONObject o=new JSONObject(); int id=rs.getInt("id_usuario");String nombre=rs.getString("nombre"),apellido=rs.getString("apellido"),email=rs.getString("email");String tel=rs.getString("telefono")!=null?rs.getString("telefono"):"";String doc=rs.getString("documento")!=null?rs.getString("documento"):"";
     o.put("id",id);o.put("nombre",nombre);o.put("apellido",apellido);o.put("email",email);o.put("password","••••••••");o.put("telefono",tel);o.put("documento",doc.isEmpty()?"Sin documento":doc);o.put("es_chofer",rs.getBoolean("es_chofer")?"Sí":"No");o.put("es_admin",rs.getBoolean("es_admin")?"Sí":"No");o.put("puntuacion",rs.getDouble("puntuacion"));o.put("fecha_registro",rs.getString("fecha_registro"));
     String ne=nombre.replace("\"","\\\"").replace("'","\\'"),ae=apellido.replace("\"","\\\"").replace("'","\\'"),ee=email.replace("\"","\\\"").replace("'","\\'"),te=tel.replace("\"","\\\"").replace("'","\\'");
     o.put("accion","<button type='button' class='btn btn-warning btn-sm' data-toggle='modal' data-target='#exampleModal' onclick='titulo(\"Editar Usuario\", \"modificar\", \"Modificar\"), rellenar("+id+", \""+ne+"\", \""+ae+"\", \""+ee+"\", \""+te+"\")'><i class='fas fa-edit'></i></button> <button type='button' class='btn btn-danger btn-sm' data-toggle='modal' data-target='#exampleModalE' onclick='bntdelete("+id+")'><i class='fas fa-trash'></i></button> <a class='fletex-report-action' target='_blank' title='Ver reporte detallado' href='controlador/reporte_admin.jsp?tipo=usuario_detalle&id="+id+"'><i class='fas fa-file-alt'></i></a>");arr.put(o);
   }out.print(arr.toString());
 } else if("buscar".equals(tipoop)){
   int id=Integer.parseInt(request.getParameter("pk"));pstmt=conn.prepareStatement("SELECT id_usuario,nombre,apellido,email,telefono,documento,es_admin FROM usuarios WHERE id_usuario=?");pstmt.setInt(1,id);rs=pstmt.executeQuery();
   if(rs.next()){JSONObject o=new JSONObject();o.put("id",rs.getInt("id_usuario"));o.put("nombre",rs.getString("nombre"));o.put("apellido",rs.getString("apellido"));o.put("email",rs.getString("email"));o.put("telefono",rs.getString("telefono")!=null?rs.getString("telefono"):"");o.put("documento",rs.getString("documento")!=null?rs.getString("documento"):"");o.put("es_admin",rs.getBoolean("es_admin"));out.print(o.toString());}else out.print("{}");
 } else if("cargar".equals(tipoop)){
   String nombre=request.getParameter("nombre"),apellido=request.getParameter("apellido"),email=request.getParameter("email"),password=request.getParameter("password"),telefono=request.getParameter("telefono"),documento=request.getParameter("documento");boolean esAdmin="true".equals(request.getParameter("es_admin"));documento=documento==null?"":documento.trim();
   if(!esAdmin&&documento.isEmpty()){out.print("El usuario cliente debe tener un documento");return;}
   pstmt=conn.prepareStatement("SELECT COUNT(*) FROM usuarios WHERE LOWER(email)=LOWER(?) OR (?<>'' AND LOWER(documento)=LOWER(?))");pstmt.setString(1,email);pstmt.setString(2,documento);pstmt.setString(3,documento);rs=pstmt.executeQuery();rs.next();if(rs.getInt(1)>0){out.print("El email o documento ya está registrado");return;}rs.close();pstmt.close();
   pstmt=conn.prepareStatement("INSERT INTO usuarios(nombre,apellido,email,password_hash,telefono,documento,es_admin) VALUES(?,?,?,?,?,?,?)");pstmt.setString(1,nombre);pstmt.setString(2,apellido);pstmt.setString(3,email);pstmt.setString(4,password);if(telefono!=null&&!telefono.isEmpty())pstmt.setString(5,telefono);else pstmt.setNull(5,Types.VARCHAR);if(documento.isEmpty())pstmt.setNull(6,Types.VARCHAR);else pstmt.setString(6,documento);pstmt.setBoolean(7,esAdmin);pstmt.executeUpdate();out.print("Usuario creado correctamente");
 } else if("modificar".equals(tipoop)){
   int id=Integer.parseInt(request.getParameter("pk"));String nombre=request.getParameter("nombre"),apellido=request.getParameter("apellido"),email=request.getParameter("email"),password=request.getParameter("password"),telefono=request.getParameter("telefono"),documento=request.getParameter("documento");boolean esAdmin="true".equals(request.getParameter("es_admin"));documento=documento==null?"":documento.trim();if(!esAdmin&&documento.isEmpty()){out.print("El usuario cliente debe tener un documento");return;}
   pstmt=conn.prepareStatement("SELECT COUNT(*) FROM usuarios WHERE (LOWER(email)=LOWER(?) OR (?<>'' AND LOWER(documento)=LOWER(?))) AND id_usuario<>?");pstmt.setString(1,email);pstmt.setString(2,documento);pstmt.setString(3,documento);pstmt.setInt(4,id);rs=pstmt.executeQuery();rs.next();if(rs.getInt(1)>0){out.print("El email o documento ya está registrado");return;}rs.close();pstmt.close();
   boolean cambia=password!=null&&!password.isEmpty();String sql=cambia?"UPDATE usuarios SET nombre=?,apellido=?,email=?,password_hash=?,telefono=?,documento=?,es_admin=? WHERE id_usuario=?":"UPDATE usuarios SET nombre=?,apellido=?,email=?,telefono=?,documento=?,es_admin=? WHERE id_usuario=?";pstmt=conn.prepareStatement(sql);int i=1;pstmt.setString(i++,nombre);pstmt.setString(i++,apellido);pstmt.setString(i++,email);if(cambia)pstmt.setString(i++,password);if(telefono!=null&&!telefono.isEmpty())pstmt.setString(i++,telefono);else pstmt.setNull(i++,Types.VARCHAR);if(documento.isEmpty())pstmt.setNull(i++,Types.VARCHAR);else pstmt.setString(i++,documento);pstmt.setBoolean(i++,esAdmin);pstmt.setInt(i,id);pstmt.executeUpdate();out.print("Usuario modificado correctamente");
 } else if("eliminar".equals(tipoop)){pstmt=conn.prepareStatement("DELETE FROM usuarios WHERE id_usuario=?");pstmt.setInt(1,Integer.parseInt(request.getParameter("pk")));pstmt.executeUpdate();out.print("Usuario eliminado correctamente");}
}catch(Exception e){out.print("Error: "+e.getMessage());e.printStackTrace();}finally{if(rs!=null)try{rs.close();}catch(Exception e){}if(pstmt!=null)try{pstmt.close();}catch(Exception e){}}
%>
