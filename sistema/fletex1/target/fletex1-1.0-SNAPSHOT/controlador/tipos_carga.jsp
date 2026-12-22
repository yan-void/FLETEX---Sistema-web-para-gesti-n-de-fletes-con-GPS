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
request.setCharacterEncoding("UTF-8");
response.setCharacterEncoding("UTF-8");
response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
response.setHeader("Pragma", "no-cache");
response.setDateHeader("Expires", 0);

String tipoop = request.getParameter("tipo");
PreparedStatement ps = null;
ResultSet rs = null;
try {
    if ("listar".equals(tipoop)) {
        JSONArray arr = new JSONArray();
        ps = conn.prepareStatement("SELECT id_tipo_carga,nombre_carga,descripcion,tarifa_por_km,tarifa_base FROM tipos_carga ORDER BY id_tipo_carga DESC");
        rs = ps.executeQuery();
        while (rs.next()) {
            JSONObject o = new JSONObject();
            int id = rs.getInt("id_tipo_carga");
            String nombre = rs.getString("nombre_carga");
            String descripcionCompleta = rs.getString("descripcion");
            String descripcionTabla = descripcionCompleta == null ? "" : descripcionCompleta;
            if (descripcionTabla.length() > 100) descripcionTabla = descripcionTabla.substring(0, 100) + "...";
            double porKm = rs.getDouble("tarifa_por_km");
            double base = rs.getDouble("tarifa_base");

            o.put("id", id);
            o.put("nombre", nombre);
            o.put("descripcion", descripcionTabla);
            o.put("tarifa_base", "Gs. " + String.format("%,.0f", base).replace(",", "."));
            o.put("tarifa_por_km", "Gs. " + String.format("%,.0f", porKm).replace(",", ".") + "/km");

            // JSON embebido en atributos data-* evita romper el botón con comillas o apóstrofes.
            String n = JSONObject.quote(nombre == null ? "" : nombre);
            String d = JSONObject.quote(descripcionCompleta == null ? "" : descripcionCompleta);
            o.put("accion",
                "<button type='button' class='btn btn-warning btn-sm btn-editar-carga' data-toggle='modal' data-target='#exampleModal' " +
                "data-id='" + id + "' data-nombre='" + n.replace("'", "&#39;") + "' data-descripcion='" + d.replace("'", "&#39;") + "' " +
                "data-km='" + porKm + "' data-base='" + base + "'><i class='fas fa-edit'></i></button> " +
                "<button type='button' class='btn btn-danger btn-sm' data-toggle='modal' data-target='#exampleModalE' onclick='bntdelete(" + id + ")'><i class='fas fa-trash'></i></button>"
            );
            arr.put(o);
        }
        out.print(arr.toString());
    } else if ("cargar".equals(tipoop)) {
        String nombre = request.getParameter("nombre_carga");
        String descripcion = request.getParameter("descripcion");
        double porKm = Double.parseDouble(request.getParameter("tarifa_por_km"));
        double base = Double.parseDouble(request.getParameter("tarifa_base"));
        if (nombre == null || nombre.trim().length() < 3) { out.print("El nombre del tipo de carga no es válido"); return; }
        if (porKm < 0 || base < 0) { out.print("Las tarifas no pueden ser negativas"); return; }
        ps = conn.prepareStatement("SELECT COUNT(*) FROM tipos_carga WHERE LOWER(nombre_carga)=LOWER(?)");
        ps.setString(1, nombre.trim()); rs = ps.executeQuery(); rs.next();
        if (rs.getInt(1) > 0) { out.print("El tipo de carga '" + nombre + "' ya está registrado"); return; }
        rs.close(); ps.close();
        ps = conn.prepareStatement("INSERT INTO tipos_carga(nombre_carga,descripcion,tarifa_por_km,tarifa_base) VALUES(?,?,?,?)");
        ps.setString(1, nombre.trim());
        if (descripcion == null || descripcion.trim().isEmpty()) ps.setNull(2, Types.VARCHAR); else ps.setString(2, descripcion.trim());
        ps.setDouble(3, porKm); ps.setDouble(4, base);
        ps.executeUpdate();
        out.print("Tipo de carga cargado correctamente");
    } else if ("modificar".equals(tipoop)) {
        int id = Integer.parseInt(request.getParameter("pk"));
        String nombre = request.getParameter("nombre_carga");
        String descripcion = request.getParameter("descripcion");
        double porKm = Double.parseDouble(request.getParameter("tarifa_por_km"));
        double base = Double.parseDouble(request.getParameter("tarifa_base"));
        if (nombre == null || nombre.trim().length() < 3) { out.print("El nombre del tipo de carga no es válido"); return; }
        if (porKm < 0 || base < 0) { out.print("Las tarifas no pueden ser negativas"); return; }
        ps = conn.prepareStatement("SELECT COUNT(*) FROM tipos_carga WHERE LOWER(nombre_carga)=LOWER(?) AND id_tipo_carga<>?");
        ps.setString(1, nombre.trim()); ps.setInt(2, id); rs = ps.executeQuery(); rs.next();
        if (rs.getInt(1) > 0) { out.print("El tipo de carga '" + nombre + "' ya está registrado"); return; }
        rs.close(); ps.close();
        ps = conn.prepareStatement("UPDATE tipos_carga SET nombre_carga=?,descripcion=?,tarifa_por_km=?,tarifa_base=? WHERE id_tipo_carga=?");
        ps.setString(1, nombre.trim());
        if (descripcion == null || descripcion.trim().isEmpty()) ps.setNull(2, Types.VARCHAR); else ps.setString(2, descripcion.trim());
        ps.setDouble(3, porKm); ps.setDouble(4, base); ps.setInt(5, id);
        ps.executeUpdate();
        out.print("Tipo de carga modificado correctamente");
    } else if ("eliminar".equals(tipoop)) {
        int id = Integer.parseInt(request.getParameter("pk"));
        ps = conn.prepareStatement("SELECT COUNT(*) FROM pedidos_detalle_carga WHERE id_tipo_carga=?");
        ps.setInt(1, id); rs = ps.executeQuery(); rs.next();
        if (rs.getInt(1) > 0) { out.print("No se puede eliminar el tipo de carga porque está utilizado en pedidos"); return; }
        rs.close(); ps.close();
        ps = conn.prepareStatement("SELECT COUNT(*) FROM vehiculo_tipos_carga WHERE id_tipo_carga=?");
        ps.setInt(1, id); rs = ps.executeQuery(); rs.next();
        if (rs.getInt(1) > 0) { out.print("No se puede eliminar el tipo de carga porque está asignado a vehículos"); return; }
        rs.close(); ps.close();
        ps = conn.prepareStatement("DELETE FROM tipos_carga WHERE id_tipo_carga=?"); ps.setInt(1, id); ps.executeUpdate();
        out.print("Tipo de carga eliminado correctamente");
    }
} catch (Exception e) {
    if ("listar".equals(tipoop)) out.print("[]"); else out.print("Error: " + e.getMessage());
    e.printStackTrace();
} finally {
    if (rs != null) try { rs.close(); } catch (Exception ignored) {}
    if (ps != null) try { ps.close(); } catch (Exception ignored) {}
}
%>
