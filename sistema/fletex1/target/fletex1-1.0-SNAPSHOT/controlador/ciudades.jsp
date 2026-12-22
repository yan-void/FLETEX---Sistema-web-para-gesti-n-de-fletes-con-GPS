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
    
    // Listar ciudades en formato json.
    if ("listar".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            rs = st.executeQuery("SELECT id_ciudad, nombre_ciudad FROM ciudades ORDER BY id_ciudad DESC");
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                String nombreCiudad = rs.getString("nombre_ciudad");
                obj.put("id", rs.getInt("id_ciudad"));
                obj.put("nombre", nombreCiudad);
                
                // Escapar comillas simples para el botón
                String nombreEscapado = nombreCiudad.replace("'", "\\'");
                
                obj.put("accion", 
                    "<button type='button' class='btn btn-warning btn-sm' data-toggle='modal' data-target='#exampleModal' " +
                    "onclick='titulo(\"Editar Ciudad\", \"modificar\", \"Modificar\"); rellenar(" + 
                    rs.getInt("id_ciudad") + ", \"" + nombreEscapado + "\")'><i class='fas fa-edit'></i></button> " +
                    "<button type='button' class='btn btn-danger btn-sm' data-toggle='modal' data-target='#exampleModalE' " +
                    "onclick='bntdelete(" + rs.getInt("id_ciudad") + ")'><i class='fas fa-trash'></i></button>"
                );
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
            e.printStackTrace();
        }
    }
    // Cargar nueva ciudad.
    else if ("cargar".equals(tipoop)) {
        String nombre_ciudad = request.getParameter("nombre_ciudad");
        
        try {
            // Verificar si ya existe
            rs = st.executeQuery("SELECT COUNT(*) FROM ciudades WHERE nombre_ciudad = '" + nombre_ciudad + "'");
            rs.next();
            if (rs.getInt(1) > 0) {
                out.print("La ciudad '" + nombre_ciudad + "' ya está registrada");
            } else {
                st.executeUpdate("INSERT INTO ciudades(nombre_ciudad) VALUES('" + nombre_ciudad + "')");
                out.print("Ciudad cargada correctamente");
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Modificar ciudad.
    else if ("modificar".equals(tipoop)) {
        String cod_ciudad = request.getParameter("pk");
        String nombre_ciudad = request.getParameter("nombre_ciudad");
        
        try {
            // Verificar si ya existe (excluyendo la actual)
            rs = st.executeQuery("SELECT COUNT(*) FROM ciudades WHERE nombre_ciudad = '" + nombre_ciudad + "' AND id_ciudad != " + cod_ciudad);
            rs.next();
            if (rs.getInt(1) > 0) {
                out.print("La ciudad '" + nombre_ciudad + "' ya está registrada");
            } else {
                st.executeUpdate("UPDATE ciudades SET nombre_ciudad='" + nombre_ciudad + "' WHERE id_ciudad=" + cod_ciudad);
                out.print("Ciudad modificada correctamente");
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Eliminar ciudad.
    else if ("eliminar".equals(tipoop)) {
        String cod_ciudad = request.getParameter("pk");
        try {
            
            
            
                
            
                // Verificar si hay barrios asociados
                rs = st.executeQuery("SELECT COUNT(*) FROM barrios WHERE id_ciudad = " + cod_ciudad);
                rs.next();
                int barriosAsociados = rs.getInt(1);
                
                if (barriosAsociados > 0) {
                    out.print("No se puede eliminar la ciudad porque tiene barrios asociados");
                } else {
                    st.executeUpdate("DELETE FROM ciudades WHERE id_ciudad=" + cod_ciudad);
                    out.print("Ciudad eliminada correctamente");
                }
            
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
%>