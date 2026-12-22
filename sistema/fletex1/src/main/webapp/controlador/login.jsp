<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ include file="conexion.jsp" %>
<%
request.setCharacterEncoding("UTF-8");
String tipo = request.getParameter("tipo");
String user = request.getParameter("usuario");
String password = request.getParameter("pass");

if ("login".equals(tipo)) {
    PreparedStatement ps = null;
    ResultSet rs = null;
    try {
        ps = conn.prepareStatement("SELECT id_usuario, nombre, es_chofer, es_admin FROM usuarios WHERE (LOWER(nombre) = LOWER(?) OR LOWER(email) = LOWER(?)) AND password_hash = ?");
        ps.setString(1, user != null ? user.trim() : "");
        ps.setString(2, user != null ? user.trim() : "");
        ps.setString(3, password != null ? password : "");
        rs = ps.executeQuery();
        if (rs.next()) {
            // Renueva la sesión al autenticar para evitar reutilizar una sesión anterior.
            HttpSession sesionAnterior = request.getSession(false);
            if (sesionAnterior != null) sesionAnterior.invalidate();
            HttpSession sesionLogin = request.getSession(true);
            sesionLogin.setMaxInactiveInterval(30 * 60);
            sesionLogin.setAttribute("logueado", "1");
            sesionLogin.setAttribute("user", rs.getString("nombre"));
            sesionLogin.setAttribute("id", String.valueOf(rs.getInt("id_usuario")));
            sesionLogin.setAttribute("id_usuario", rs.getInt("id_usuario"));
            sesionLogin.setAttribute("es_chofer", rs.getBoolean("es_chofer"));
            sesionLogin.setAttribute("es_admin", rs.getBoolean("es_admin"));
            sesionLogin.setAttribute("modo_actual", rs.getBoolean("es_admin") ? "ADMIN" : "CLIENTE");
            out.print("1");
        } else {
            out.print("<div class='alert alert-danger' role='alert'>Usuario o contraseña no válidos</div>");
        }
    } catch (Exception e) {
        out.print("<div class='alert alert-danger'>Error al iniciar sesión: " + e.getMessage() + "</div>");
    } finally {
        try { if (rs != null) rs.close(); } catch (Exception ignore) {}
        try { if (ps != null) ps.close(); } catch (Exception ignore) {}
        try { if (conn != null && !conn.isClosed()) conn.close(); } catch (Exception ignore) {}
    }
}
%>