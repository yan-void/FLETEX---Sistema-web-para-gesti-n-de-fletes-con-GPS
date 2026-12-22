<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%
request.setCharacterEncoding("UTF-8");
HttpSession sp=request.getSession(false);
if(sp==null || !"1".equals(String.valueOf(sp.getAttribute("logueado")))){response.sendRedirect("../index.jsp");return;}
Integer uid=null;try{uid=Integer.valueOf(String.valueOf(sp.getAttribute("id_usuario")));}catch(Exception e){try{uid=Integer.valueOf(String.valueOf(sp.getAttribute("id")));}catch(Exception x){}}
if(uid==null){response.sendRedirect("../index.jsp");return;}
String nombre=request.getParameter("nombre"),apellido=request.getParameter("apellido"),email=request.getParameter("email"),telefono=request.getParameter("telefono");
String documento=request.getParameter("documento");
String actual=request.getParameter("password_actual"),nueva=request.getParameter("password_nueva"),repetir=request.getParameter("password_repetir");
String licencia=request.getParameter("licencia");
String bancoChofer=request.getParameter("banco_chofer"),numeroCuentaChofer=request.getParameter("numero_cuenta_chofer"),titularCuentaChofer=request.getParameter("titular_cuenta_chofer");
boolean esAdminPerfil=Boolean.TRUE.equals(sp.getAttribute("es_admin"));
boolean esChofer=!esAdminPerfil && Boolean.TRUE.equals(sp.getAttribute("es_chofer")); boolean disponible="1".equals(request.getParameter("disponible"));
Connection c=null;PreparedStatement ps=null;ResultSet rs=null;
try{
 if(nombre==null||nombre.trim().isEmpty()||apellido==null||apellido.trim().isEmpty()||email==null||email.trim().isEmpty()||telefono==null||telefono.trim().isEmpty()) throw new Exception("Completa todos los datos personales obligatorios.");
 documento=documento==null?"":documento.trim();
 if(!esAdminPerfil && documento.isEmpty()) throw new Exception("Debes registrar tu documento (RUC o cédula de identidad).");
 if(nueva!=null&&!nueva.isEmpty()&&!nueva.equals(repetir)) throw new Exception("Las nuevas contraseñas no coinciden.");
 Class.forName("org.postgresql.Driver");c=com.mycompany.fletex1.util.ConexionDB.getConnection();c.setAutoCommit(false);
 ps=c.prepareStatement("SELECT id_usuario,email,telefono,documento FROM usuarios WHERE (LOWER(email)=LOWER(?) OR telefono=? OR (?<>'' AND LOWER(documento)=LOWER(?))) AND id_usuario<>? LIMIT 1");
 ps.setString(1,email.trim());ps.setString(2,telefono.trim());ps.setString(3,documento);ps.setString(4,documento);ps.setInt(5,uid);rs=ps.executeQuery();
 if(rs.next()){String em=rs.getString("email"),tel=rs.getString("telefono"),doc=rs.getString("documento");if(em!=null&&em.equalsIgnoreCase(email.trim()))throw new Exception("El correo ya está registrado en otra cuenta.");if(tel!=null&&tel.equals(telefono.trim()))throw new Exception("El teléfono ya está registrado en otra cuenta.");if(!documento.isEmpty()&&doc!=null&&doc.equalsIgnoreCase(documento))throw new Exception("El documento ya está registrado en otra cuenta.");}rs.close();ps.close();
 if(nueva!=null&&!nueva.isEmpty()){
   ps=c.prepareStatement("SELECT password_hash FROM usuarios WHERE id_usuario=?");ps.setInt(1,uid);rs=ps.executeQuery();if(!rs.next()||actual==null||!actual.equals(rs.getString(1)))throw new Exception("La contraseña actual no es correcta.");rs.close();ps.close();
   ps=c.prepareStatement("UPDATE usuarios SET nombre=?,apellido=?,email=?,telefono=?,documento=?,password_hash=? WHERE id_usuario=?");ps.setString(1,nombre.trim());ps.setString(2,apellido.trim());ps.setString(3,email.trim());ps.setString(4,telefono.trim());ps.setString(5,documento.isEmpty()?null:documento);ps.setString(6,nueva);ps.setInt(7,uid);ps.executeUpdate();ps.close();
 } else {
   ps=c.prepareStatement("UPDATE usuarios SET nombre=?,apellido=?,email=?,telefono=?,documento=? WHERE id_usuario=?");ps.setString(1,nombre.trim());ps.setString(2,apellido.trim());ps.setString(3,email.trim());ps.setString(4,telefono.trim());ps.setString(5,documento.isEmpty()?null:documento);ps.setInt(6,uid);ps.executeUpdate();ps.close();
 }
 if(esChofer){
   if(licencia==null||licencia.trim().isEmpty())throw new Exception("La licencia es obligatoria para el perfil de chofer.");
   ps=c.prepareStatement("UPDATE choferes SET licencia=?,disponible=? WHERE id_chofer=?");ps.setString(1,licencia.trim());ps.setBoolean(2,disponible);ps.setInt(3,uid);ps.executeUpdate();ps.close();

   String banco=bancoChofer==null?"":bancoChofer.trim();
   String numero=numeroCuentaChofer==null?"":numeroCuentaChofer.trim();
   String titular=titularCuentaChofer==null?"":titularCuentaChofer.trim();
   boolean alguno=!banco.isEmpty()||!numero.isEmpty()||!titular.isEmpty();
   boolean todos=!banco.isEmpty()&&!numero.isEmpty()&&!titular.isEmpty();
   if(alguno&&!todos) throw new Exception("Para registrar tus datos bancarios debes completar banco, número de cuenta y titular.");
   if(todos){
     ps=c.prepareStatement("INSERT INTO cuentas_bancarias_chofer (id_chofer,banco,numero_cuenta,titular,fecha_actualizacion) VALUES (?,?,?,?,CURRENT_TIMESTAMP) ON CONFLICT (id_chofer) DO UPDATE SET banco=EXCLUDED.banco,numero_cuenta=EXCLUDED.numero_cuenta,titular=EXCLUDED.titular,fecha_actualizacion=CURRENT_TIMESTAMP");
     ps.setInt(1,uid);ps.setString(2,banco);ps.setString(3,numero);ps.setString(4,titular);ps.executeUpdate();ps.close();
   } else {
     ps=c.prepareStatement("DELETE FROM cuentas_bancarias_chofer WHERE id_chofer=?");ps.setInt(1,uid);ps.executeUpdate();ps.close();
   }
 }
 c.commit();sp.setAttribute("user",nombre.trim());sp.setAttribute("perfil_mensaje","Perfil actualizado correctamente.");sp.setAttribute("perfil_tipo","ok");
}catch(Exception e){try{if(c!=null)c.rollback();}catch(Exception x){}sp.setAttribute("perfil_mensaje",e.getMessage()!=null?e.getMessage():"No se pudo actualizar el perfil.");sp.setAttribute("perfil_tipo","error");}
finally{try{if(rs!=null)rs.close();}catch(Exception x){}try{if(ps!=null)ps.close();}catch(Exception x){}try{if(c!=null)c.close();}catch(Exception x){}}
response.sendRedirect("../perfil.jsp");
%>
