<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
request.setCharacterEncoding("UTF-8");
response.setCharacterEncoding("UTF-8");
%>
<%
HttpSession s = request.getSession(false);
if (s == null || !"1".equals(String.valueOf(s.getAttribute("logueado")))) {
    response.sendRedirect("../index.jsp");
    return;
}
boolean esAdmin = Boolean.TRUE.equals(s.getAttribute("es_admin"));
boolean esChofer = Boolean.TRUE.equals(s.getAttribute("es_chofer"));
String modo = request.getParameter("modo");
if (esAdmin) {
    s.setAttribute("modo_actual", "ADMIN");
} else if ("chofer".equalsIgnoreCase(modo) && esChofer) {
    s.setAttribute("modo_actual", "CHOFER");
} else {
    s.setAttribute("modo_actual", "CLIENTE");
}
response.sendRedirect("../dashboard.jsp");
%>