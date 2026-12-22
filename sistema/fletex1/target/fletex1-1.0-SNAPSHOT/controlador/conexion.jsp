<%@page pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@page import="java.util.*"%>
<%@page import="java.io.*" %>

<%
// Configura la codificación y evita exponer la conexión como una página pública.
request.setCharacterEncoding("UTF-8");
response.setCharacterEncoding("UTF-8");
String rutaConexion = request.getServletPath();
if (rutaConexion != null && rutaConexion.endsWith("/controlador/conexion.jsp")) {
    response.sendError(404);
    return;
}
%>
<%
    Connection conn = null;

    Class.forName("org.postgresql.Driver");
    conn = com.mycompany.fletex1.util.ConexionDB.getConnection();
%>