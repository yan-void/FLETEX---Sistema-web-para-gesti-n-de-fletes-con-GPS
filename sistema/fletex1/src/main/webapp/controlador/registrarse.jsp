<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@ include file="conexion.jsp" %>
<%
request.setCharacterEncoding("UTF-8");
PreparedStatement ps = null;
ResultSet rs = null;
try {
    String tipo = request.getParameter("tipo");
    if (!"crear".equals(tipo)) {
        out.print("<div class='alert alert-danger'>Operación no válida.</div>");
        return;
    }

    String nombre = request.getParameter("nombre");
    String apellido = request.getParameter("apellido");
    String email = request.getParameter("email");
    String telefono = request.getParameter("telefono");
    String documento = request.getParameter("documento");
    String pass = request.getParameter("pass");
    String passRep = request.getParameter("pass_rep");

    nombre = nombre == null ? "" : nombre.trim();
    apellido = apellido == null ? "" : apellido.trim();
    email = email == null ? "" : email.trim().toLowerCase();
    telefono = telefono == null ? "" : telefono.trim();
    documento = documento == null ? "" : documento.trim();
    pass = pass == null ? "" : pass;
    passRep = passRep == null ? "" : passRep;

    if (nombre.isEmpty() || apellido.isEmpty() || email.isEmpty() || telefono.isEmpty() || documento.isEmpty() || pass.isEmpty()) {
        out.print("<div class='alert alert-warning'>Completa todos los campos obligatorios.</div>");
        return;
    }
    if (!email.matches("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$")) {
        out.print("<div class='alert alert-warning'>Ingresa un correo electrónico válido.</div>");
        return;
    }
    if (!pass.equals(passRep)) {
        out.print("<div class='alert alert-warning'>Las contraseñas no coinciden.</div>");
        return;
    }
    if (pass.length() < 3) {
        out.print("<div class='alert alert-warning'>La contraseña debe tener al menos 3 caracteres.</div>");
        return;
    }

    ps = conn.prepareStatement("SELECT email, telefono, documento FROM usuarios WHERE LOWER(email)=LOWER(?) OR telefono=? OR LOWER(documento)=LOWER(?) LIMIT 1");
    ps.setString(1, email); ps.setString(2, telefono); ps.setString(3, documento);
    rs = ps.executeQuery();
    if (rs.next()) {
        String emailExistente=rs.getString("email"), telExistente=rs.getString("telefono"), docExistente=rs.getString("documento");
        if(emailExistente!=null&&emailExistente.equalsIgnoreCase(email)) out.print("<div class='alert alert-warning'>Ese correo electrónico ya está registrado.</div>");
        else if(telExistente!=null&&telExistente.equals(telefono)) out.print("<div class='alert alert-warning'>Ese número de teléfono ya está registrado.</div>");
        else if(docExistente!=null&&docExistente.equalsIgnoreCase(documento)) out.print("<div class='alert alert-warning'>Ese documento ya está registrado.</div>");
        else out.print("<div class='alert alert-warning'>Los datos ingresados ya pertenecen a una cuenta.</div>");
        return;
    }
    rs.close(); rs=null; ps.close(); ps=null;

    ps = conn.prepareStatement("INSERT INTO usuarios(nombre, apellido, email, password_hash, telefono, documento, es_chofer, es_admin) VALUES (?, ?, ?, ?, ?, ?, false, false)");
    ps.setString(1,nombre); ps.setString(2,apellido); ps.setString(3,email); ps.setString(4,pass); ps.setString(5,telefono); ps.setString(6,documento);
    ps.executeUpdate();
    out.print("1");
} catch (SQLException e) {
    String msg = e.getMessage() == null ? "" : e.getMessage().toLowerCase();
    if (msg.contains("usuarios_email_key")) {
        out.print("<div class='alert alert-warning'>Ese correo electrónico ya está registrado.</div>");
    } else if (msg.contains("usuarios_telefono_key")) {
        out.print("<div class='alert alert-warning'>Ese número de teléfono ya está registrado.</div>");
    } else {
        out.print("<div class='alert alert-danger'>No se pudo crear la cuenta. Verifica los datos e inténtalo nuevamente.</div>");
    }
} catch (Exception e) {
    out.print("<div class='alert alert-danger'>No se pudo crear la cuenta.</div>");
} finally {
    try { if (rs != null) rs.close(); } catch (Exception ignore) {}
    try { if (ps != null) ps.close(); } catch (Exception ignore) {}
    try { if (conn != null && !conn.isClosed()) conn.close(); } catch (Exception ignore) {}
}
%>
