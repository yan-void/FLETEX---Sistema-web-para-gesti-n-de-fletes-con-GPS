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
    
    // Listar tipos de vehículo en formato json.
    if ("listar".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            rs = st.executeQuery("SELECT id_tipo_vehiculo, nombre_tipo, descripcion FROM tipos_vehiculo ORDER BY id_tipo_vehiculo DESC");
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                obj.put("id", rs.getInt("id_tipo_vehiculo"));
                obj.put("nombre", rs.getString("nombre_tipo"));
                
                String descripcion = rs.getString("descripcion");
                if (descripcion != null && descripcion.length() > 100) {
                    descripcion = descripcion.substring(0, 100) + "...";
                }
                obj.put("descripcion", descripcion != null ? descripcion : "");
                
                // Escapar comillas simples para el botón
                String nombreTipo = rs.getString("nombre_tipo").replace("'", "\\'");
                String descripcionTipo = (descripcion != null ? descripcion.replace("'", "\\'") : "");
                
                obj.put("accion", 
                    "<button type='button' class='btn btn-warning btn-sm' data-toggle='modal' data-target='#exampleModal' " +
                    "onclick='titulo(\"Editar Tipo de Vehículo\", \"modificar\", \"Modificar\"); rellenar(" + 
                    rs.getInt("id_tipo_vehiculo") + ", \"" + nombreTipo + "\", \"" + descripcionTipo + "\")'><i class='fas fa-edit'></i></button> " +
                    "<button type='button' class='btn btn-danger btn-sm' data-toggle='modal' data-target='#exampleModalE' " +
                    "onclick='bntdelete(" + rs.getInt("id_tipo_vehiculo") + ")'><i class='fas fa-trash'></i></button>"
                );
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
            e.printStackTrace();
        }
    }
    // Cargar nuevo tipo de vehículo.
    else if ("cargar".equals(tipoop)) {
        String nombre_tipo = request.getParameter("nombre_tipo");
        String descripcion = request.getParameter("descripcion");
        
        try {
            // Verificar si ya existe
            rs = st.executeQuery("SELECT COUNT(*) FROM tipos_vehiculo WHERE nombre_tipo = '" + nombre_tipo + "'");
            rs.next();
            if (rs.getInt(1) > 0) {
                out.print("El tipo '" + nombre_tipo + "' ya está registrado");
            } else {
                String descripcionValue = (descripcion != null && !descripcion.trim().isEmpty()) ? "'" + descripcion + "'" : "NULL";
                st.executeUpdate("INSERT INTO tipos_vehiculo(nombre_tipo, descripcion) VALUES('" + nombre_tipo + "', " + descripcionValue + ")");
                out.print("Tipo de vehículo cargado correctamente");
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Modificar tipo de vehículo.
    else if ("modificar".equals(tipoop)) {
        String cod_tipo = request.getParameter("pk");
        String nombre_tipo = request.getParameter("nombre_tipo");
        String descripcion = request.getParameter("descripcion");
        
        try {
            // Verificar si ya existe (excluyendo el actual)
            rs = st.executeQuery("SELECT COUNT(*) FROM tipos_vehiculo WHERE nombre_tipo = '" + nombre_tipo + "' AND id_tipo_vehiculo != " + cod_tipo);
            rs.next();
            if (rs.getInt(1) > 0) {
                out.print("El tipo '" + nombre_tipo + "' ya está registrado");
            } else {
                String descripcionValue = (descripcion != null && !descripcion.trim().isEmpty()) ? "descripcion='" + descripcion + "'" : "descripcion=NULL";
                st.executeUpdate("UPDATE tipos_vehiculo SET nombre_tipo='" + nombre_tipo + "', " + descripcionValue + " WHERE id_tipo_vehiculo=" + cod_tipo);
                out.print("Tipo de vehículo modificado correctamente");
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Eliminar tipo de vehículo.
    else if ("eliminar".equals(tipoop)) {
        String cod_tipo = request.getParameter("pk");
        try {
            // Verificar si hay vehículos asociados
            rs = st.executeQuery("SELECT COUNT(*) FROM vehiculos WHERE id_tipo_vehiculo = " + cod_tipo);
            rs.next();
            if (rs.getInt(1) > 0) {
                out.print("No se puede eliminar el tipo porque tiene vehículos asociados");
            } else {
                st.executeUpdate("DELETE FROM tipos_vehiculo WHERE id_tipo_vehiculo=" + cod_tipo);
                out.print("Tipo de vehículo eliminado correctamente");
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
%>