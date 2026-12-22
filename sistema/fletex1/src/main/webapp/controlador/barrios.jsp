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
    
    // Listar barrios en formato json.
    if ("listar".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            rs = st.executeQuery(
                "SELECT b.id_barrio, b.nombre_barrio, b.id_ciudad, c.nombre_ciudad " +
                "FROM barrios b " +
                "INNER JOIN ciudades c ON b.id_ciudad = c.id_ciudad " +
                "ORDER BY b.id_barrio DESC"
            );
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                String nombreBarrio = rs.getString("nombre_barrio");
                String nombreCiudad = rs.getString("nombre_ciudad");
                
                obj.put("id", rs.getInt("id_barrio"));
                obj.put("ciudad", nombreCiudad);
                obj.put("barrio", nombreBarrio);
                
                // Escapar caracteres especiales
                String barrioEscapado = nombreBarrio.replace("'", "\\'");
                String ciudadEscapada = nombreCiudad.replace("'", "\\'");
                int idCiudad = rs.getInt("id_ciudad");
                
                obj.put("accion", 
                    "<button type='button' class='btn btn-warning btn-sm' data-toggle='modal' data-target='#exampleModal' " +
                    "onclick='titulo(\"Editar Barrio\", \"modificar\", \"Modificar\"); rellenar(" + 
                    rs.getInt("id_barrio") + ", " + 
                    idCiudad + ", \"" + barrioEscapado + "\", \"" + ciudadEscapada + "\")'><i class='fas fa-edit'></i></button> " +
                    "<button type='button' class='btn btn-danger btn-sm' data-toggle='modal' data-target='#exampleModalE' " +
                    "onclick='bntdelete(" + rs.getInt("id_barrio") + ")'><i class='fas fa-trash'></i></button>"
                );
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
            e.printStackTrace();
        }
    }
    // Listar ciudades para el select.
    else if ("listar_ciudades".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            rs = st.executeQuery("SELECT id_ciudad, nombre_ciudad FROM ciudades ORDER BY nombre_ciudad");
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                obj.put("id", rs.getInt("id_ciudad"));
                obj.put("nombre", rs.getString("nombre_ciudad"));
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
        }
    }
    // Cargar nuevo barrio.
    else if ("cargar".equals(tipoop)) {
        String id_ciudad = request.getParameter("id_ciudad");
        String nombre_barrio = request.getParameter("nombre_barrio");
        
        try {
            // Verificar si el barrio ya existe para esa ciudad
            rs = st.executeQuery("SELECT COUNT(*) FROM barrios WHERE id_ciudad = " + id_ciudad + 
                                " AND nombre_barrio = '" + nombre_barrio + "'");
            rs.next();
            if (rs.getInt(1) > 0) {
                out.print("El barrio '" + nombre_barrio + "' ya existe para esta ciudad");
            } else {
                st.executeUpdate("INSERT INTO barrios(id_ciudad, nombre_barrio) VALUES(" + id_ciudad + ", '" + nombre_barrio + "')");
                out.print("Barrio cargado correctamente");
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Modificar barrio.
    else if ("modificar".equals(tipoop)) {
        String cod_barrio = request.getParameter("pk");
        String nombre_barrio = request.getParameter("nombre_barrio");
        
        try {
            // Obtener el id_ciudad actual del barrio
            rs = st.executeQuery("SELECT id_ciudad FROM barrios WHERE id_barrio = " + cod_barrio);
            rs.next();
            String ciudadActual = rs.getString("id_ciudad");
            
            // Verificar si el barrio ya existe para esa ciudad (excluyendo el actual)
            rs = st.executeQuery("SELECT COUNT(*) FROM barrios WHERE id_ciudad = " + ciudadActual + 
                                " AND nombre_barrio = '" + nombre_barrio + "' AND id_barrio != " + cod_barrio);
            rs.next();
            if (rs.getInt(1) > 0) {
                out.print("El barrio '" + nombre_barrio + "' ya existe para esta ciudad");
            } else {
                st.executeUpdate("UPDATE barrios SET nombre_barrio='" + nombre_barrio + "' WHERE id_barrio=" + cod_barrio);
                out.print("Barrio modificado correctamente");
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Eliminar barrio.
    else if ("eliminar".equals(tipoop)) {
        String cod_barrio = request.getParameter("pk");
        try {
            // Verificar si hay usuarios asociados
            
            
                st.executeUpdate("DELETE FROM barrios WHERE id_barrio=" + cod_barrio);
                out.print("Barrio eliminado correctamente");
            
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
%>