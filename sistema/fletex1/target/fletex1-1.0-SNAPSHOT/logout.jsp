<%@page pageEncoding="UTF-8"%>
<%
// Cierra la sesión actual y evita reutilizar contenido protegido desde la caché.
response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
response.setHeader("Pragma", "no-cache");
response.setDateHeader("Expires", 0);

HttpSession sesion = request.getSession(false);
if (sesion != null) sesion.invalidate();
response.sendRedirect("index.jsp");
%>
