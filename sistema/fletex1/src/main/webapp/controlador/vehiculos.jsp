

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
    
    // Listar vehículos en formato json.
    if ("listar".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            rs = st.executeQuery(
                "SELECT v.id_vehiculo, v.chapa, v.cedula_verde, v.capacidad_carga, " +
                "c.id_chofer, u.nombre, u.apellido, " +
                "m.id_marca, m.nombre_marca, " +
                "md.id_modelo, md.nombre_modelo, " +
                "col.id_color, col.nombre_color, " +
                "tv.id_tipo_vehiculo, tv.nombre_tipo " +
                "FROM vehiculos v " +
                "INNER JOIN choferes c ON v.id_chofer = c.id_chofer " +
                "INNER JOIN usuarios u ON c.id_chofer = u.id_usuario " +
                "INNER JOIN marcas_vehiculo m ON v.id_marca = m.id_marca " +
                "INNER JOIN modelos_vehiculo md ON v.id_modelo = md.id_modelo " +
                "INNER JOIN colores_vehiculo col ON v.id_color = col.id_color " +
                "INNER JOIN tipos_vehiculo tv ON v.id_tipo_vehiculo = tv.id_tipo_vehiculo " +
                "ORDER BY v.id_vehiculo DESC"
            );
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                obj.put("id", rs.getInt("id_vehiculo"));
                obj.put("chofer", rs.getString("nombre") + " " + rs.getString("apellido"));
                obj.put("marca", rs.getString("nombre_marca"));
                obj.put("modelo", rs.getString("nombre_modelo"));
                obj.put("color", rs.getString("nombre_color"));
                obj.put("tipo", rs.getString("nombre_tipo"));
                obj.put("chapa", rs.getString("chapa"));
                obj.put("cedula_verde", rs.getString("cedula_verde"));
                
                double capacidad = rs.getDouble("capacidad_carga");
                String capacidadBadge = "";
                if (capacidad >= 2000) capacidadBadge = "<span class='capacidad-alta'>" + capacidad + " kg</span>";
                else if (capacidad >= 1000) capacidadBadge = "<span class='capacidad-media'>" + capacidad + " kg</span>";
                else capacidadBadge = "<span class='capacidad-baja'>" + capacidad + " kg</span>";
                obj.put("capacidad", capacidadBadge);
                
                obj.put("accion", 
                    "<button type='button' class='btn btn-warning btn-sm' data-toggle='modal' data-target='#exampleModal' " +
                    "onclick='titulo(\"Editar Vehículo\", \"modificar\", \"Modificar\"); rellenar(" + 
                    rs.getInt("id_vehiculo") + ", " + 
                    rs.getInt("id_chofer") + ", " + 
                    rs.getInt("id_marca") + ", " + 
                    rs.getInt("id_modelo") + ", " + 
                    rs.getInt("id_color") + ", " + 
                    rs.getInt("id_tipo_vehiculo") + ", \"" + 
                    rs.getString("chapa") + "\", \"" + 
                    rs.getString("cedula_verde") + "\", " + 
                    rs.getDouble("capacidad_carga") + ", \"" + 
                    rs.getString("nombre") + " " + rs.getString("apellido") + "\", \"" + 
                    rs.getString("nombre_marca") + "\", \"" + 
                    rs.getString("nombre_modelo") + "\", \"" + 
                    rs.getString("nombre_color") + "\", \"" + 
                    rs.getString("nombre_tipo") + "\")'><i class='fas fa-edit'></i></button> " +
                    "<button type='button' class='btn btn-danger btn-sm' data-toggle='modal' data-target='#exampleModalE' " +
                    "onclick='bntdelete(" + rs.getInt("id_vehiculo") + ")'><i class='fas fa-trash'></i></button> " +
                    "<a class='fletex-report-action' target='_blank' title='Ver reporte detallado' href='controlador/reporte_admin.jsp?tipo=vehiculo_detalle&id=" + rs.getInt("id_vehiculo") + "'><i class='fas fa-file-alt'></i></a>"
                );
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
            e.printStackTrace();
        }
    }
    // Listar choferes.
    else if ("listar_choferes".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            rs = st.executeQuery(
                "SELECT c.id_chofer, u.nombre, u.apellido FROM choferes c " +
                "INNER JOIN usuarios u ON c.id_chofer = u.id_usuario ORDER BY u.nombre"
            );
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                obj.put("id", rs.getInt("id_chofer"));
                obj.put("nombre", rs.getString("nombre") + " " + rs.getString("apellido"));
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
        }
    }
    // Listar marcas.
    else if ("listar_marcas".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            rs = st.executeQuery("SELECT id_marca, nombre_marca FROM marcas_vehiculo ORDER BY nombre_marca");
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                obj.put("id", rs.getInt("id_marca"));
                obj.put("nombre", rs.getString("nombre_marca"));
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
        }
    }
    // Listar modelos por marca.
    else if ("listar_modelos".equals(tipoop)) {
        String id_marca = request.getParameter("id_marca");
        JSONArray jsonArray = new JSONArray();
        try {
            rs = st.executeQuery("SELECT id_modelo, nombre_modelo FROM modelos_vehiculo WHERE id_marca = " + id_marca + " ORDER BY nombre_modelo");
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                obj.put("id", rs.getInt("id_modelo"));
                obj.put("nombre", rs.getString("nombre_modelo"));
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
        }
    }
    // Listar colores.
    else if ("listar_colores".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            rs = st.executeQuery("SELECT id_color, nombre_color FROM colores_vehiculo ORDER BY nombre_color");
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                obj.put("id", rs.getInt("id_color"));
                obj.put("nombre", rs.getString("nombre_color"));
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
        }
    }
    // Listar tipos de vehículo.
    else if ("listar_tipos".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            rs = st.executeQuery("SELECT id_tipo_vehiculo, nombre_tipo FROM tipos_vehiculo ORDER BY nombre_tipo");
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                obj.put("id", rs.getInt("id_tipo_vehiculo"));
                obj.put("nombre", rs.getString("nombre_tipo"));
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
        }
    }
    // Cargar nuevo vehículo.
    else if ("cargar".equals(tipoop)) {
        String id_chofer = request.getParameter("id_chofer");
        String id_marca = request.getParameter("id_marca");
        String id_modelo = request.getParameter("id_modelo");
        String id_color = request.getParameter("id_color");
        String id_tipo_vehiculo = request.getParameter("id_tipo_vehiculo");
        String chapa = request.getParameter("chapa");
        String cedula_verde = request.getParameter("cedula_verde");
        String capacidad_carga = request.getParameter("capacidad_carga");
        
        try {
            rs = st.executeQuery("SELECT COUNT(*) FROM vehiculos WHERE chapa = '" + chapa + "'");
            rs.next();
            if (rs.getInt(1) > 0) {
                out.print("La chapa ya está registrada");
            } else {
                rs = st.executeQuery("SELECT COUNT(*) FROM vehiculos WHERE cedula_verde = '" + cedula_verde + "'");
                rs.next();
                if (rs.getInt(1) > 0) {
                    out.print("La cédula verde ya está registrada");
                } else {
                    double capacidad = Double.parseDouble(capacidad_carga);
                    st.executeUpdate("INSERT INTO vehiculos(id_chofer, id_marca, id_modelo, id_color, id_tipo_vehiculo, chapa, cedula_verde, capacidad_carga) " +
                                    "VALUES(" + id_chofer + ", " + id_marca + ", " + id_modelo + ", " + id_color + ", " + id_tipo_vehiculo + 
                                    ", '" + chapa + "', '" + cedula_verde + "', " + capacidad + ")");
                    out.print("Vehículo cargado correctamente");
                }
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Modificar vehículo.
    else if ("modificar".equals(tipoop)) {
        String cod_vehiculo = request.getParameter("pk");
        String chapa = request.getParameter("chapa");
        String cedula_verde = request.getParameter("cedula_verde");
        String capacidad_carga = request.getParameter("capacidad_carga");
        
        try {
            int idVehiculo = Integer.parseInt(cod_vehiculo);
            double capacidad = Double.parseDouble(capacidad_carga);
            if (capacidad <= 0) { out.print("La capacidad debe ser mayor a 0"); return; }
            PreparedStatement pv = conn.prepareStatement("SELECT COUNT(*) FROM vehiculos WHERE chapa=? AND id_vehiculo<>?");
            pv.setString(1, chapa); pv.setInt(2, idVehiculo); ResultSet rv = pv.executeQuery(); rv.next();
            if (rv.getInt(1) > 0) { rv.close(); pv.close(); out.print("La chapa ya está registrada"); return; }
            rv.close(); pv.close();
            pv = conn.prepareStatement("SELECT COUNT(*) FROM vehiculos WHERE cedula_verde=? AND id_vehiculo<>?");
            pv.setString(1, cedula_verde); pv.setInt(2, idVehiculo); rv = pv.executeQuery(); rv.next();
            if (rv.getInt(1) > 0) { rv.close(); pv.close(); out.print("La cédula verde ya está registrada"); return; }
            rv.close(); pv.close();
            pv = conn.prepareStatement("UPDATE vehiculos SET chapa=?, cedula_verde=?, capacidad_carga=? WHERE id_vehiculo=?");
            pv.setString(1, chapa); pv.setString(2, cedula_verde); pv.setDouble(3, capacidad); pv.setInt(4, idVehiculo);
            pv.executeUpdate(); pv.close();
            out.print("Vehículo modificado correctamente");
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Eliminar vehículo.
    else if ("eliminar".equals(tipoop)) {
        String cod_vehiculo = request.getParameter("pk");
        try {
            st.executeUpdate("DELETE FROM vehiculos WHERE id_vehiculo=" + cod_vehiculo);
            out.print("Vehículo eliminado correctamente");
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
%>