<%@page contentType="application/json; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="org.json.JSONArray"%>
<%@page import="org.json.JSONObject"%>
<%
request.setCharacterEncoding("UTF-8");
response.setCharacterEncoding("UTF-8");
%>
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
    String tipoop = request.getParameter("tipo");
    Statement st = null;
    ResultSet rs = null;
    st = conn.createStatement();
    
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);
    
    // Listar colores en formato json.
    if ("listar".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            rs = st.executeQuery("SELECT id_color, nombre_color FROM colores_vehiculo ORDER BY id_color DESC");
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                String nombreColor = rs.getString("nombre_color");
                obj.put("id", rs.getInt("id_color"));
                obj.put("nombre", nombreColor);
                
                // Determinar clase CSS para el preview de color
                String colorPreview = "";
                switch(nombreColor.toLowerCase()) {
                    case "rojo": colorPreview = "style='background-color: #dc3545'"; break;
                    case "azul": colorPreview = "style='background-color: #007bff'"; break;
                    case "negro": colorPreview = "style='background-color: #343a40'"; break;
                    case "blanco": colorPreview = "style='background-color: #f8f9fa'"; break;
                    case "gris": colorPreview = "style='background-color: #6c757d'"; break;
                    case "verde": colorPreview = "style='background-color: #28a745'"; break;
                    case "amarillo": colorPreview = "style='background-color: #ffc107'"; break;
                    case "naranja": colorPreview = "style='background-color: #fd7e14'"; break;
                    default: colorPreview = "";
                }
                
                obj.put("accion", 
                    "<button type='button' class='btn btn-warning btn-sm' data-toggle='modal' data-target='#exampleModal' " +
                    "onclick='titulo(\"Editar Color\", \"modificar\", \"Modificar\"); rellenar(" + 
                    rs.getInt("id_color") + ", \"" + nombreColor + "\")'><i class='fas fa-edit'></i></button> " +
                    "<button type='button' class='btn btn-danger btn-sm' data-toggle='modal' data-target='#exampleModalE' " +
                    "onclick='bntdelete(" + rs.getInt("id_color") + ")'><i class='fas fa-trash'></i></button>"
                );
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
            e.printStackTrace();
        }
    }
    // Cargar nuevo color.
    else if ("cargar".equals(tipoop)) {
        String nombre_color = request.getParameter("nombre_color");
        
        try {
            // Verificar si ya existe
            rs = st.executeQuery("SELECT COUNT(*) FROM colores_vehiculo WHERE nombre_color = '" + nombre_color + "'");
            rs.next();
            if (rs.getInt(1) > 0) {
                out.print("El color '" + nombre_color + "' ya está registrado");
            } else {
                st.executeUpdate("INSERT INTO colores_vehiculo(nombre_color) VALUES('" + nombre_color + "')");
                out.print("Color cargado correctamente");
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Modificar color.
    else if ("modificar".equals(tipoop)) {
        String cod_color = request.getParameter("pk");
        String nombre_color = request.getParameter("nombre_color");
        
        try {
            // Verificar si ya existe (excluyendo el actual)
            rs = st.executeQuery("SELECT COUNT(*) FROM colores_vehiculo WHERE nombre_color = '" + nombre_color + "' AND id_color != " + cod_color);
            rs.next();
            if (rs.getInt(1) > 0) {
                out.print("El color '" + nombre_color + "' ya está registrado");
            } else {
                st.executeUpdate("UPDATE colores_vehiculo SET nombre_color='" + nombre_color + "' WHERE id_color=" + cod_color);
                out.print("Color modificado correctamente");
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Eliminar color.
    else if ("eliminar".equals(tipoop)) {
        String cod_color = request.getParameter("pk");
        try {
            // Verificar si hay vehículos asociados
            rs = st.executeQuery("SELECT COUNT(*) FROM vehiculos WHERE id_color = " + cod_color);
            rs.next();
            if (rs.getInt(1) > 0) {
                out.print("No se puede eliminar el color porque tiene vehículos asociados");
            } else {
                st.executeUpdate("DELETE FROM colores_vehiculo WHERE id_color=" + cod_color);
                out.print("Color eliminado correctamente");
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
%>