<%@page contentType="application/json; charset=UTF-8" pageEncoding="UTF-8"%>
<%
request.setCharacterEncoding("UTF-8");
response.setCharacterEncoding("UTF-8");
%>
<%
// Control de acceso al resumen del usuario autenticado.
HttpSession seguridadDashboard = request.getSession(false);
if (seguridadDashboard == null || !"1".equals(String.valueOf(seguridadDashboard.getAttribute("logueado")))) {
    response.setStatus(401);
    out.print("{\"error\":\"Sesión no válida.\"}");
    return;
}
if (!Boolean.TRUE.equals(seguridadDashboard.getAttribute("es_admin"))) {
    response.setStatus(403);
    out.print("{\"error\":\"Resumen disponible únicamente para administradores.\"}");
    return;
}
%>
<%@ include file="conexion.jsp" %>

<%
    Statement st = conn.createStatement();
    ResultSet rs;
    
    int usuarios = 0, choferes = 0, vehiculos = 0, ciudades = 0;
    
    try {
        rs = st.executeQuery("SELECT COUNT(*) FROM usuarios");
        if (rs.next()) usuarios = rs.getInt(1);
        
        rs = st.executeQuery("SELECT COUNT(*) FROM choferes");
        if (rs.next()) choferes = rs.getInt(1);
        
        rs = st.executeQuery("SELECT COUNT(*) FROM vehiculos");
        if (rs.next()) vehiculos = rs.getInt(1);
        
        rs = st.executeQuery("SELECT COUNT(*) FROM ciudades");
        if (rs.next()) ciudades = rs.getInt(1);
        
        out.print("{\"usuarios\":" + usuarios + ",\"choferes\":" + choferes + 
                  ",\"vehiculos\":" + vehiculos + ",\"ciudades\":" + ciudades + "}");
    } catch (Exception e) {
        out.print("{\"error\":\"" + e.getMessage() + "\"}");
    }
%>