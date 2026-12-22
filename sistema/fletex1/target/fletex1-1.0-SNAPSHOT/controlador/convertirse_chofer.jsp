<%@page contentType="application/json; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="org.json.JSONObject"%>
<%@ include file="conexion.jsp" %>
<%
request.setCharacterEncoding("UTF-8");
JSONObject json = new JSONObject();
HttpSession s = request.getSession(false);
if (s == null || !"1".equals(String.valueOf(s.getAttribute("logueado")))) {
    json.put("ok", false); json.put("mensaje", "Sesión no válida."); out.print(json.toString());
    if (conn != null) try { conn.close(); } catch(Exception ignore) {}
    return;
}
if (Boolean.TRUE.equals(s.getAttribute("es_admin"))) {
    json.put("ok", false); json.put("mensaje", "El administrador no necesita realizar esta conversión."); out.print(json.toString());
    if (conn != null) try { conn.close(); } catch(Exception ignore) {}
    return;
}
String licencia = request.getParameter("licencia");
if (licencia == null || licencia.trim().isEmpty()) {
    json.put("ok", false); json.put("mensaje", "Completa el número de licencia."); out.print(json.toString());
    if (conn != null) try { conn.close(); } catch(Exception ignore) {}
    return;
}
int idUsuario = Integer.parseInt(String.valueOf(s.getAttribute("id")));
PreparedStatement ps = null; ResultSet rs = null;
try {
    conn.setAutoCommit(false);
    ps = conn.prepareStatement("SELECT id_chofer FROM choferes WHERE id_chofer=?"); ps.setInt(1,idUsuario); rs=ps.executeQuery();
    if (rs.next()) {
        conn.rollback(); s.setAttribute("es_chofer", true);
        json.put("ok", false); json.put("mensaje", "Tu cuenta ya está registrada como chofer.");
    } else {
        rs.close(); ps.close();
        ps = conn.prepareStatement("SELECT documento FROM usuarios WHERE id_usuario=? FOR UPDATE"); ps.setInt(1,idUsuario); rs=ps.executeQuery();
        if(!rs.next()) throw new Exception("No se encontró el usuario.");
        String documento=rs.getString("documento");
        if(documento==null||documento.trim().isEmpty()) throw new Exception("Antes de convertirte en chofer debes registrar tu documento en Mi perfil.");
        rs.close(); ps.close();
        ps = conn.prepareStatement("SELECT 1 FROM choferes WHERE licencia=?"); ps.setString(1,licencia.trim()); rs=ps.executeQuery();
        if (rs.next()) { conn.rollback(); json.put("ok", false); json.put("mensaje", "La licencia ya está registrada por otro chofer."); }
        else { rs.close(); ps.close();
            ps=conn.prepareStatement("INSERT INTO choferes(id_chofer,licencia,disponible) VALUES(?,?,true)"); ps.setInt(1,idUsuario); ps.setString(2,licencia.trim()); ps.executeUpdate(); ps.close();
            ps=conn.prepareStatement("UPDATE usuarios SET es_chofer=true WHERE id_usuario=?"); ps.setInt(1,idUsuario); ps.executeUpdate();
            conn.commit();
            s.setAttribute("es_chofer", true); s.setAttribute("modo_actual", "CLIENTE");
            json.put("ok", true); json.put("mensaje", "¡Registro completado! Ya puedes iniciar como chofer desde el menú de cliente.");
        }
    }
} catch(Exception e) {
    try { conn.rollback(); } catch(Exception ignore) {}
    json.put("ok", false); json.put("mensaje", "Error: " + e.getMessage());
} finally {
    try { if(rs!=null) rs.close(); } catch(Exception ignore) {}
    try { if(ps!=null) ps.close(); } catch(Exception ignore) {}
    try { if(conn!=null && !conn.isClosed()) conn.close(); } catch(Exception ignore) {}
}
out.print(json.toString());
%>