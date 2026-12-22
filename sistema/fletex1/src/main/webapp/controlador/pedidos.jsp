<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.text.Normalizer" %>
<%@ page import="org.json.JSONObject" %>
<%@ page import="org.json.JSONArray" %>
<%@page import="com.mycompany.fletex1.util.CargaChecklistService"%>
<%@ include file="conexion.jsp" %>
<% request.setCharacterEncoding("UTF-8"); response.setCharacterEncoding("UTF-8"); %>



<%!
    public String escapeJson(String texto) {
        if (texto == null) return "";
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < texto.length(); i++) {
            char c = texto.charAt(i);
            switch (c) {
                case '"': sb.append("\\\""); break;
                case '\\': sb.append("\\\\"); break;
                case '\b': sb.append("\\b"); break;
                case '\f': sb.append("\\f"); break;
                case '\n': sb.append("\\n"); break;
                case '\r': sb.append("\\r"); break;
                case '\t': sb.append("\\t"); break;
                default:
                    if (c < 0x20) {
                        sb.append(String.format("\\u%04x", (int) c));
                    } else {
                        sb.append(c);
                    }
            }
        }
        return sb.toString();
    }
    
    public String normalizarLugar(String texto) {
        if (texto == null) return "";
        String n = Normalizer.normalize(texto.trim(), Normalizer.Form.NFD);
        n = n.replaceAll("\\p{M}", "");
        n = n.toUpperCase(java.util.Locale.ROOT);
        n = n.replaceAll("[^A-Z0-9Ñ ]", " ");
        n = n.replaceAll("\\s+", " ").trim();
        return n;
    }

    public String formatNumber(long num) {
        return String.format("%,d", num).replace(",", ".");
    }

    // El método de pago de los pedidos se obtiene siempre desde la BD.
    // El método de pago se determina desde la configuración de la base de datos.
    public int obtenerMetodoTransferencia(Connection conn) throws SQLException {
        int idMetodo = 0;
        PreparedStatement psMetodo = null;
        ResultSet rsMetodo = null;
        try {
            psMetodo = conn.prepareStatement(
                "SELECT id_metodo_pago FROM metodos_pago " +
                "WHERE UPPER(nombre_metodo) LIKE '%TRANSFERENCIA%' " +
                "ORDER BY id_metodo_pago LIMIT 1"
            );
            rsMetodo = psMetodo.executeQuery();
            if (rsMetodo.next()) idMetodo = rsMetodo.getInt(1);
        } finally {
            try { if (rsMetodo != null) rsMetodo.close(); } catch (Exception ignore) {}
            try { if (psMetodo != null) psMetodo.close(); } catch (Exception ignore) {}
        }
        if (idMetodo == 0) throw new SQLException("No está configurado el método TRANSFERENCIA BANCARIA.");
        return idMetodo;
    }
%>

<%
    String tipoop = request.getParameter("tipo");
    if (tipoop == null || tipoop.isEmpty()) {
        tipoop = request.getParameter("listar");
    }
    String idciudad = request.getParameter("idciudad");
// el cliente del pedido SIEMPRE se obtiene de la sesión autenticada.
    // El identificador del cliente se toma únicamente de la sesión.
    HttpSession sesionPedidoCtrl = request.getSession(false);
    Integer idClienteSesion = null;
    if (sesionPedidoCtrl != null) {
        Object idObj = sesionPedidoCtrl.getAttribute("id_usuario");
        if (idObj instanceof Integer) {
            idClienteSesion = (Integer) idObj;
        } else if (sesionPedidoCtrl.getAttribute("id") != null) {
            try { idClienteSesion = Integer.parseInt(sesionPedidoCtrl.getAttribute("id").toString()); } catch (Exception ignore) {}
        }
    }
// crear/modificar pedidos es una operación exclusiva del modo CLIENTE.
    if (sesionPedidoCtrl == null || !"1".equals(String.valueOf(sesionPedidoCtrl.getAttribute("logueado")))) {
        response.setStatus(401);
        out.print("Debes iniciar sesión.");
        try { if (conn != null) conn.close(); } catch (Exception ignore) {}
        return;
    }
    boolean pedidoEsAdmin = Boolean.TRUE.equals(sesionPedidoCtrl.getAttribute("es_admin"));
    String pedidoModo = sesionPedidoCtrl.getAttribute("modo_actual") != null
        ? String.valueOf(sesionPedidoCtrl.getAttribute("modo_actual")) : "CLIENTE";
    if (pedidoEsAdmin || !"CLIENTE".equals(pedidoModo)) {
        response.setStatus(403);
        out.print("Esta operación está disponible únicamente en modo cliente.");
        try { if (conn != null) conn.close(); } catch (Exception ignore) {}
        return;
    }

    Statement st = null;
    PreparedStatement pst = null;
    ResultSet rs = null;
    ResultSet rsId = null;
    st = conn.createStatement();

    // Selects.
    if ("rellenarusuarios".equals(tipoop)) {
        try {
            rs = st.executeQuery("SELECT id_usuario, nombre, apellido FROM usuarios ORDER BY nombre");
            while (rs.next()) {
                out.print("<option value='" + rs.getString("id_usuario") + "'>" + rs.getString("nombre") + " " + rs.getString("apellido") + "</option>");
            }
        } catch (Exception e) { out.println("<option value=''>Error PSQL: " + e.getMessage() + "</option>"); }
    } 
    else if ("rellenartipovehiculo".equals(tipoop)) {
        try {
            rs = st.executeQuery("SELECT id_tipo_vehiculo, nombre_tipo FROM tipos_vehiculo ORDER BY nombre_tipo");
            while (rs.next()) {
                out.print("<option value='" + rs.getString("id_tipo_vehiculo") + "'>" + rs.getString("nombre_tipo") + "</option>");
            }
        } catch (Exception e) { out.println("<option value=''>Error PSQL: " + e.getMessage() + "</option>"); }
    }
    else if ("rellenarmetodopago".equals(tipoop)) {
        try {
            rs = st.executeQuery("SELECT id_metodo_pago, nombre_metodo FROM metodos_pago WHERE UPPER(nombre_metodo) LIKE '%TRANSFERENCIA%' ORDER BY id_metodo_pago LIMIT 1");
            while (rs.next()) {
                out.print("<option value='" + rs.getString("id_metodo_pago") + "'>" + rs.getString("nombre_metodo") + "</option>");
            }
        } catch (Exception e) { out.println("<option value=''>Error PSQL: " + e.getMessage() + "</option>"); }
    }
    else if ("rellenarciudades".equals(tipoop)) {
        try {
            rs = st.executeQuery("SELECT id_ciudad, nombre_ciudad FROM ciudades ORDER BY nombre_ciudad");
            while (rs.next()) {
                out.print("<option value='" + rs.getString("id_ciudad") + "'>" + rs.getString("nombre_ciudad") + "</option>");
            }
        } catch (Exception e) { out.println("<option value=''>Error PSQL: " + e.getMessage() + "</option>"); }
    }
    else if ("rellenarbarrios".equals(tipoop)) {
        try {
            rs = st.executeQuery("SELECT id_barrio, nombre_barrio FROM barrios WHERE id_ciudad = " + idciudad + " ORDER BY nombre_barrio");
            while (rs.next()) {
                out.print("<option value='" + rs.getString("id_barrio") + "'>" + rs.getString("nombre_barrio") + "</option>");
            }
        } catch (Exception e) { out.println("<option value=''>Error PSQL: " + e.getMessage() + "</option>"); }
    }
    else if ("vehiculoscompatibles".equals(tipoop)) {
        response.setContentType("application/json;charset=UTF-8");
        JSONObject resp=new JSONObject(); JSONArray arr=new JSONArray();
        try {
            int idPedido=Integer.parseInt(request.getParameter("idpedido"));
            pst=conn.prepareStatement("SELECT 1 FROM pedidos WHERE id_pedido=? AND id_cliente=?"); pst.setInt(1,idPedido);pst.setInt(2,idClienteSesion);rs=pst.executeQuery(); if(!rs.next()) throw new Exception("Pedido no encontrado."); rs.close();pst.close();
            // Un solo resultado por chofer: si posee varios vehículos compatibles se muestra uno de ellos.
            // La lista final se ordena por mejor puntuación para que el cliente vea primero a los mejores calificados.
            String q="SELECT z.id_vehiculo,z.nombre_marca,z.nombre_modelo,z.chapa,z.chofer,z.puntuacion,z.cargas FROM ("+
              "SELECT DISTINCT ON (v.id_chofer) v.id_chofer,v.id_vehiculo,m.nombre_marca,md.nombre_modelo,v.chapa,u.nombre||' '||u.apellido AS chofer,COALESCE(u.puntuacion,0) puntuacion,"+
              "(SELECT string_agg(tc.nombre_carga, ', ' ORDER BY tc.nombre_carga) FROM vehiculo_tipos_carga x JOIN tipos_carga tc ON tc.id_tipo_carga=x.id_tipo_carga WHERE x.id_vehiculo=v.id_vehiculo) cargas "+
              "FROM pedidos p JOIN vehiculos v ON v.id_tipo_vehiculo=p.id_tipo_vehiculo_solicitado JOIN choferes ch ON ch.id_chofer=v.id_chofer AND ch.disponible=TRUE JOIN usuarios u ON u.id_usuario=v.id_chofer JOIN marcas_vehiculo m ON m.id_marca=v.id_marca JOIN modelos_vehiculo md ON md.id_modelo=v.id_modelo "+
              "WHERE p.id_pedido=? AND NOT EXISTS (SELECT 1 FROM (SELECT DISTINCT id_tipo_carga FROM pedidos_detalle_carga WHERE id_pedido=p.id_pedido) req WHERE NOT EXISTS (SELECT 1 FROM vehiculo_tipos_carga vtc WHERE vtc.id_vehiculo=v.id_vehiculo AND vtc.id_tipo_carga=req.id_tipo_carga)) "+
              "ORDER BY v.id_chofer,v.id_vehiculo) z ORDER BY z.puntuacion DESC,z.chofer,z.id_vehiculo";
            pst=conn.prepareStatement(q);pst.setInt(1,idPedido);rs=pst.executeQuery();while(rs.next()){JSONObject o=new JSONObject();o.put("id",rs.getInt(1));o.put("marca",rs.getString(2));o.put("modelo",rs.getString(3));o.put("chapa",rs.getString(4));o.put("chofer",rs.getString(5));o.put("puntuacion",rs.getDouble(6));o.put("cargas",rs.getString(7));arr.put(o);}
            resp.put("ok",true);resp.put("vehiculos",arr);
        } catch(Exception e){resp.put("ok",false);resp.put("mensaje",e.getMessage());}
        out.print(resp.toString());
    }
    else if ("resolverubicacion".equals(tipoop)) {
        response.setContentType("application/json;charset=UTF-8");
        try {
            String ciudadDetectada = request.getParameter("ciudad");
            String barrioDetectado = request.getParameter("barrio");
            if (ciudadDetectada == null || ciudadDetectada.trim().isEmpty()) {
                throw new Exception("No se recibió una ciudad válida");
            }
            if (barrioDetectado == null || barrioDetectado.trim().isEmpty()) {
                barrioDetectado = "ZONA NO IDENTIFICADA";
            }

            ciudadDetectada = ciudadDetectada.trim();
            barrioDetectado = barrioDetectado.trim();
            if (ciudadDetectada.length() > 100) ciudadDetectada = ciudadDetectada.substring(0, 100);
            if (barrioDetectado.length() > 100) barrioDetectado = barrioDetectado.substring(0, 100);

            String ciudadNormalizada = normalizarLugar(ciudadDetectada);
            int idCiudadEncontrada = 0;
            String nombreCiudadGuardada = ciudadDetectada.toUpperCase(java.util.Locale.ROOT);

            PreparedStatement psLugar = conn.prepareStatement("SELECT id_ciudad, nombre_ciudad FROM ciudades ORDER BY id_ciudad");
            ResultSet rsLugar = psLugar.executeQuery();
            while (rsLugar.next()) {
                if (normalizarLugar(rsLugar.getString("nombre_ciudad")).equals(ciudadNormalizada)) {
                    idCiudadEncontrada = rsLugar.getInt("id_ciudad");
                    nombreCiudadGuardada = rsLugar.getString("nombre_ciudad");
                    break;
                }
            }
            rsLugar.close();
            psLugar.close();

            if (idCiudadEncontrada == 0) {
                psLugar = conn.prepareStatement("INSERT INTO ciudades (nombre_ciudad) VALUES (?) RETURNING id_ciudad");
                psLugar.setString(1, nombreCiudadGuardada);
                rsLugar = psLugar.executeQuery();
                if (!rsLugar.next()) throw new Exception("No se pudo registrar la ciudad detectada");
                idCiudadEncontrada = rsLugar.getInt(1);
                rsLugar.close();
                psLugar.close();
            }

            String barrioNormalizado = normalizarLugar(barrioDetectado);
            int idBarrioEncontrado = 0;
            String nombreBarrioGuardado = barrioDetectado.toUpperCase(java.util.Locale.ROOT);
            psLugar = conn.prepareStatement("SELECT id_barrio, nombre_barrio FROM barrios WHERE id_ciudad = ? ORDER BY id_barrio");
            psLugar.setInt(1, idCiudadEncontrada);
            rsLugar = psLugar.executeQuery();
            while (rsLugar.next()) {
                if (normalizarLugar(rsLugar.getString("nombre_barrio")).equals(barrioNormalizado)) {
                    idBarrioEncontrado = rsLugar.getInt("id_barrio");
                    nombreBarrioGuardado = rsLugar.getString("nombre_barrio");
                    break;
                }
            }
            rsLugar.close();
            psLugar.close();

            if (idBarrioEncontrado == 0) {
                psLugar = conn.prepareStatement("INSERT INTO barrios (id_ciudad, nombre_barrio) VALUES (?, ?) RETURNING id_barrio");
                psLugar.setInt(1, idCiudadEncontrada);
                psLugar.setString(2, nombreBarrioGuardado);
                rsLugar = psLugar.executeQuery();
                if (!rsLugar.next()) throw new Exception("No se pudo registrar el barrio o zona detectada");
                idBarrioEncontrado = rsLugar.getInt(1);
                rsLugar.close();
                psLugar.close();
            }

            out.print("{"
                + "\"estado\":\"ok\","
                + "\"idCiudad\":" + idCiudadEncontrada + ","
                + "\"ciudad\":\"" + escapeJson(nombreCiudadGuardada) + "\","
                + "\"idBarrio\":" + idBarrioEncontrado + ","
                + "\"barrio\":\"" + escapeJson(nombreBarrioGuardado) + "\""
                + "}");
        } catch (Exception e) {
            out.print("{\"estado\":\"error\",\"mensaje\":\"" + escapeJson(e.getMessage()) + "\"}");
        }
    }
    else if ("rellenartiposcarga".equals(tipoop)) {
        try {
            rs = st.executeQuery("SELECT id_tipo_carga, nombre_carga FROM tipos_carga ORDER BY nombre_carga");
            while (rs.next()) {
                out.print("<option value='" + rs.getString("id_tipo_carga") + "'>" + rs.getString("nombre_carga") + "</option>");
            }
        } catch (Exception e) { out.println("<option value=''>Error PSQL: " + e.getMessage() + "</option>"); }
    }
    
    // Calcular tarifa automática.
    // Calcular tarifa automática.
// Calcular precio total del pedido por tipos de carga distintos.
else if ("calcular_tarifa_pedido".equals(tipoop)) {
    response.setContentType("application/json;charset=UTF-8");
    try {
        int idPedido = Integer.parseInt(request.getParameter("idpedido"));
        double distanciaMetros = Double.parseDouble(request.getParameter("distancia_metros"));
        double distanciaKm = distanciaMetros / 1000.0;

        // La cantidad NO multiplica el precio. Cada tipo de carga presente se cobra una sola vez.
        pst = conn.prepareStatement(
            "SELECT DISTINCT tc.id_tipo_carga, tc.nombre_carga, tc.tarifa_por_km, tc.tarifa_base " +
            "FROM pedidos_detalle_carga pdc " +
            "INNER JOIN tipos_carga tc ON tc.id_tipo_carga = pdc.id_tipo_carga " +
            "WHERE pdc.id_pedido = ? " +
            "ORDER BY tc.nombre_carga"
        );
        pst.setInt(1, idPedido);
        rs = pst.executeQuery();

        double total = 0.0;
        int cantidadTipos = 0;
        StringBuilder detallesJson = new StringBuilder("[");

        while (rs.next()) {
            cantidadTipos++;
            String nombreCarga = rs.getString("nombre_carga");
            double tarifaPorKm = rs.getDouble("tarifa_por_km");
            double tarifaBase = rs.getDouble("tarifa_base");

            if (tarifaPorKm == 0) tarifaPorKm = 5000;
            if (tarifaBase == 0) tarifaBase = 30000;

            double precioTipo = tarifaBase + (distanciaKm * tarifaPorKm);
            long precioTipoFinal = Math.round(precioTipo / 100.0) * 100;
            total += precioTipoFinal;

            if (detallesJson.length() > 1) detallesJson.append(",");
            detallesJson.append("{")
                .append("\"id_tipo_carga\":").append(rs.getInt("id_tipo_carga")).append(",")
                .append("\"tipo_carga\":\"").append(escapeJson(nombreCarga)).append("\",")
                .append("\"tarifa_base\":").append(Math.round(tarifaBase)).append(",")
                .append("\"tarifa_por_km\":").append(Math.round(tarifaPorKm)).append(",")
                .append("\"distancia_km\":").append(String.format(java.util.Locale.US, "%.2f", distanciaKm)).append(",")
                .append("\"precio\":").append(precioTipoFinal)
                .append("}");
        }
        detallesJson.append("]");

        if (cantidadTipos == 0) {
            out.print("{\"estado\":\"error\",\"mensaje\":\"El pedido no tiene tipos de carga\"}");
        } else {
            long totalFinal = Math.round(total);

            // Guardar el precio histórico de CADA tipo de carga para la futura factura.
            // La cantidad y las descripciones NO multiplican este valor.
            PreparedStatement pstPrecioDetalle = null;
            PreparedStatement pstTiposPrecio = null;
            ResultSet rsTiposPrecio = null;
            try {
                pstTiposPrecio = conn.prepareStatement(
                    "SELECT pdc.id_pedido_detalle_carga, tc.tarifa_por_km, tc.tarifa_base " +
                    "FROM pedidos_detalle_carga pdc " +
                    "INNER JOIN tipos_carga tc ON tc.id_tipo_carga = pdc.id_tipo_carga " +
                    "WHERE pdc.id_pedido = ?"
                );
                pstTiposPrecio.setInt(1, idPedido);
                rsTiposPrecio = pstTiposPrecio.executeQuery();

                pstPrecioDetalle = conn.prepareStatement(
                    "UPDATE pedidos_detalle_carga SET precio_servicio = ? WHERE id_pedido_detalle_carga = ?"
                );
                while (rsTiposPrecio.next()) {
                    double tarifaKmDetalle = rsTiposPrecio.getDouble("tarifa_por_km");
                    double tarifaBaseDetalle = rsTiposPrecio.getDouble("tarifa_base");
                    if (tarifaKmDetalle == 0) tarifaKmDetalle = 5000;
                    if (tarifaBaseDetalle == 0) tarifaBaseDetalle = 30000;

                    double calculadoDetalle = tarifaBaseDetalle + (distanciaKm * tarifaKmDetalle);
                    long precioServicioDetalle = Math.round(calculadoDetalle / 100.0) * 100;
                    pstPrecioDetalle.setLong(1, precioServicioDetalle);
                    pstPrecioDetalle.setInt(2, rsTiposPrecio.getInt("id_pedido_detalle_carga"));
                    pstPrecioDetalle.addBatch();
                }
                pstPrecioDetalle.executeBatch();
            } finally {
                if (rsTiposPrecio != null) try { rsTiposPrecio.close(); } catch (Exception ignore) {}
                if (pstTiposPrecio != null) try { pstTiposPrecio.close(); } catch (Exception ignore) {}
                if (pstPrecioDetalle != null) try { pstPrecioDetalle.close(); } catch (Exception ignore) {}
            }

            // El total general continúa guardándose en pedidos.precio_estimado.
            PreparedStatement pstPrecio = null;
            try {
                pstPrecio = conn.prepareStatement("UPDATE pedidos SET precio_estimado = ? WHERE id_pedido = ?");
                pstPrecio.setDouble(1, totalFinal);
                pstPrecio.setInt(2, idPedido);
                pstPrecio.executeUpdate();
            } finally {
                if (pstPrecio != null) try { pstPrecio.close(); } catch (Exception ignore) {}
            }

            out.print("{\"estado\":\"ok\",\"precio_estimado\":" + totalFinal +
                      ",\"cantidad_tipos\":" + cantidadTipos +
                      ",\"detalles\":" + detallesJson.toString() + "}");
        }
    } catch (Exception e) {
        out.print("{\"estado\":\"error\",\"mensaje\":\"" + escapeJson(e.getMessage()) + "\"}");
        e.printStackTrace();
    }
}

// Calcula una tarifa individual por tipo de carga.
else if ("calcular_tarifa".equals(tipoop)) {
    response.setContentType("application/json;charset=UTF-8");
    PrintWriter writer = response.getWriter();
    try {
        // Obtener parámetros
        double distanciaMetros = Double.parseDouble(request.getParameter("distancia_metros"));
        int idTipoVehiculo = Integer.parseInt(request.getParameter("idtipovehiculo"));
        int idTipoCarga = Integer.parseInt(request.getParameter("idtipocarga"));
        
        double tarifaPorKm = 5000;
        double tarifaBase = 30000;
        String nombreCarga = "General";
        
        // Obtener tarifa del tipo de carga.
        rs = st.executeQuery("SELECT nombre_carga, tarifa_por_km, tarifa_base FROM tipos_carga WHERE id_tipo_carga = " + idTipoCarga);
        if (rs.next()) {
            nombreCarga = rs.getString("nombre_carga");
            tarifaPorKm = rs.getDouble("tarifa_por_km");
            tarifaBase = rs.getDouble("tarifa_base");
        }
        
        // Si no tiene tarifa, usar valores por defecto
        if (tarifaPorKm == 0) {
            tarifaPorKm = 5000;
            tarifaBase = 30000;
        }
        
        // Calcular precio
        double distanciaKm = distanciaMetros / 1000;
        double precioEstimado = tarifaBase + (distanciaKm * tarifaPorKm);
        long precioFinal = Math.round(precioEstimado / 100) * 100;
        
        // Construir json manualmente (sin caracteres especiales).
        String json = "{"
            + "\"estado\":\"ok\","
            + "\"precio_estimado\":" + precioFinal + ","
            + "\"distancia_km\":" + String.format("%.2f", distanciaKm).replace(",", ".") + ","
            + "\"tarifa_por_km\":" + tarifaPorKm + ","
            + "\"tarifa_base\":" + tarifaBase + ","
            + "\"tipo_carga\":\"" + nombreCarga.replace("\"", "\\\"").replace("\n", "").replace("\r", "") + "\""
            + "}";
        
        writer.print(json);
            
    } catch (Exception e) {
        writer.print("{\"estado\":\"error\",\"mensaje\":\"" + e.getMessage().replace("\"", "\\\"") + "\"}");
    }
}

// Obtener tarifa de un tipo de carga.
else if ("obtener_tarifa_carga".equals(tipoop)) {
    response.setContentType("application/json;charset=UTF-8");
    try {
        int idTipoCarga = Integer.parseInt(request.getParameter("idtipocarga"));
        
        double tarifaPorKm = 5000; // valor por defecto
        double tarifaBase = 30000;
        
        rs = st.executeQuery("SELECT tarifa_por_km, tarifa_base FROM tipos_carga WHERE id_tipo_carga = " + idTipoCarga);
        if (rs.next()) {
            tarifaPorKm = rs.getDouble("tarifa_por_km");
            tarifaBase = rs.getDouble("tarifa_base");
        }
        
        out.print("{"
            + "\"estado\":\"ok\","
            + "\"tarifa_por_km\":" + tarifaPorKm + ","
            + "\"tarifa_base\":" + tarifaBase
            + "}");
            
    } catch (Exception e) {
        out.print("{\"estado\":\"error\",\"mensaje\":\"" + escapeJson(e.getMessage()) + "\"}");
    }
}

    // Guarda el pedido y sus datos principales.
    else if ("cargar".equals(tipoop) || "guardar".equals(tipoop)) {
        try {
            if (idClienteSesion == null) throw new Exception("Sesión no válida. Inicie sesión nuevamente.");
            int idCliente = idClienteSesion;
            int idTipoVehiculo = Integer.parseInt(request.getParameter("idtipovehiculo"));
            int idMetodoPago = obtenerMetodoTransferencia(conn);
            String fechaHoraEnvio = request.getParameter("fecha_hora_envio");
            int origenCiudad = Integer.parseInt(request.getParameter("origenciudad"));
            int origenBarrio = Integer.parseInt(request.getParameter("origenbarrio"));
            String origenGps = request.getParameter("origen_gps");
            int destinoCiudad = Integer.parseInt(request.getParameter("destinociudad"));
            int destinoBarrio = Integer.parseInt(request.getParameter("destinobarrio"));
            String destinoGps = request.getParameter("destino_gps");
            int idEstado = Integer.parseInt(request.getParameter("idestado")); // 1 = pendiente
            
            // Obtener el precio estimado.
        String precioStr = request.getParameter("precio_estimado");
        double precioEstimado = 0;
        if (precioStr != null && !precioStr.isEmpty()) {
            precioEstimado = Double.parseDouble(precioStr);
        }
            
            String[] detalleIdTipoCarga = request.getParameterValues("detalle_id_tipo_carga[]");
            String[] detalleCantidad = request.getParameterValues("detalle_cantidad[]");
            String[] detalleDescripcion = request.getParameterValues("detalle_descripcion[]");
            
            if (detalleIdTipoCarga == null || detalleIdTipoCarga.length == 0) {
                out.print("Error: No hay detalles para registrar");
                return;
            }
            
            int idPedido = 0;
            rs = st.executeQuery("SELECT id_pedido FROM pedidos WHERE id_cliente = " + idCliente + " AND id_estado_pedido = 1");
            
            if (rs.next()) {
                idPedido = rs.getInt("id_pedido");
                // Insertar detalles directamente...
                for (int i = 0; i < detalleIdTipoCarga.length; i++) {
                    int idTipoCarga = Integer.parseInt(detalleIdTipoCarga[i]);
                    int cantidad = Integer.parseInt(detalleCantidad[i]);
                    String observaciones = detalleDescripcion != null && i < detalleDescripcion.length ? detalleDescripcion[i] : "";
                    
                    String detalleTextoLegacy = cantidad + " x " + observaciones.trim();
                    pst = conn.prepareStatement(
                        "UPDATE pedidos_detalle_carga SET cantidad = cantidad + ?, " +
                        "descripciones = CASE WHEN COALESCE(BTRIM(descripciones), '') = '' THEN ? " +
                        "ELSE descripciones || E'\\n' || ? END " +
                        "WHERE id_pedido = ? AND id_tipo_carga = ?"
                    );
                    pst.setInt(1, cantidad);
                    pst.setString(2, detalleTextoLegacy);
                    pst.setString(3, detalleTextoLegacy);
                    pst.setInt(4, idPedido);
                    pst.setInt(5, idTipoCarga);
                    int filasActualizadas = pst.executeUpdate();
                    if (filasActualizadas == 0) {
                        pst = conn.prepareStatement("INSERT INTO pedidos_detalle_carga (id_pedido, id_tipo_carga, cantidad, descripciones) VALUES (?, ?, ?, ?)");
                        pst.setInt(1, idPedido);
                        pst.setInt(2, idTipoCarga);
                        pst.setInt(3, cantidad);
                        pst.setString(4, detalleTextoLegacy);
                        pst.executeUpdate();
                    }
                }
                // Actualizar el precio por si cambió la distancia o el vehículo
                st.executeUpdate("UPDATE pedidos SET precio_estimado = " + precioEstimado + " WHERE id_pedido = " + idPedido);
                out.print("Detalle agregado correctamente al pedido #" + idPedido);
                
            } else {
                // SE AGREGA precio_estimado y los GPS al INSERT
                String sqlInsert = "INSERT INTO pedidos (id_cliente, id_estado_pedido, id_tipo_vehiculo_solicitado, id_metodo_pago, fecha_hora_envio, origen_ciudad, origen_barrio, origen_gps, destino_ciudad, destino_barrio, destino_gps, precio_estimado) VALUES (" 
                        + idCliente + ", " + idEstado + ", " + idTipoVehiculo + ", " + idMetodoPago + ", '" + fechaHoraEnvio + "', " 
                        + origenCiudad + ", " + origenBarrio + ", '" + origenGps + "', " + destinoCiudad + ", " + destinoBarrio + ", '" + destinoGps + "', " + precioEstimado + ")";
                st.executeUpdate(sqlInsert);
                
                rsId = st.executeQuery("SELECT currval('pedidos_id_pedido_seq')");
                if (rsId.next()) idPedido = rsId.getInt(1);
                
                for (int i = 0; i < detalleIdTipoCarga.length; i++) {
                    int idTipoCarga = Integer.parseInt(detalleIdTipoCarga[i]);
                    int cantidad = Integer.parseInt(detalleCantidad[i]);
                    String observaciones = detalleDescripcion != null && i < detalleDescripcion.length ? detalleDescripcion[i] : "";
                    pst = conn.prepareStatement("INSERT INTO pedidos_detalle_carga (id_pedido, id_tipo_carga, cantidad, descripciones) VALUES (?, ?, ?, ?)");
                    pst.setInt(1, idPedido);
                    pst.setInt(2, idTipoCarga);
                    pst.setInt(3, cantidad);
                    pst.setString(4, cantidad + " x " + observaciones.trim());
                    pst.executeUpdate();
                }
                out.print("Pedido #" + idPedido + " creado correctamente");
            }
            
        } catch (Exception e) { out.print("Error: " + e.getMessage()); e.printStackTrace(); }
    }
    // Guardar pedido (ajax / dinámico).
    else if ("agregardetalle".equals(tipoop)) {
        response.setContentType("application/json;charset=UTF-8");
        try {
            conn.setAutoCommit(false);
            String idPedidoParam = request.getParameter("idpedido");
            int idTipoCarga = Integer.parseInt(request.getParameter("idtipocarga"));
            int cantidad = Integer.parseInt(request.getParameter("cantidad"));
            String descripcion = request.getParameter("descripcion");
            if (descripcion == null) descripcion = "";

            int idPedido = 0;
            boolean esNuevoPedido = false;

            if (idPedidoParam != null && !idPedidoParam.isEmpty()) {
                idPedido = Integer.parseInt(idPedidoParam);
            } else {
                if (idClienteSesion == null) throw new Exception("Sesión no válida. Inicie sesión nuevamente.");
                int idCliente = idClienteSesion;
                int idTipoVehiculo = Integer.parseInt(request.getParameter("idtipovehiculo"));
                int idMetodoPago = obtenerMetodoTransferencia(conn);
                String fechaHoraEnvio = request.getParameter("fecha_hora_envio");
                int origenCiudad = Integer.parseInt(request.getParameter("origenciudad"));
                int origenBarrio = Integer.parseInt(request.getParameter("origenbarrio"));
                String origenGps = request.getParameter("origen_gps");
                if (origenGps == null) origenGps = "";
                int destinoCiudad = Integer.parseInt(request.getParameter("destinociudad"));
                int destinoBarrio = Integer.parseInt(request.getParameter("destinobarrio"));
                String destinoGps = request.getParameter("destino_gps");
                if (destinoGps == null) destinoGps = "";
                
                String precioStr = request.getParameter("precio_estimado");
                double precioEstimado = (precioStr != null && !precioStr.isEmpty()) ? Double.parseDouble(precioStr) : 0.0;

                // Si el navegador inicia un pedido nuevo, NO se reutiliza un borrador PENDIENTE
                // de una visita anterior. Primero se eliminan borradores abandonados del cliente.
                // Esto evita que cargas canceladas o de una pantalla recargada reaparezcan y se cobren.
                PreparedStatement psBorradores = conn.prepareStatement(
                    "DELETE FROM pedidos_detalle_carga WHERE id_pedido IN " +
                    "(SELECT id_pedido FROM pedidos WHERE id_cliente=? AND id_estado_pedido=1)"
                );
                psBorradores.setInt(1, idCliente);
                psBorradores.executeUpdate();
                psBorradores.close();
                psBorradores = conn.prepareStatement("DELETE FROM pedidos WHERE id_cliente=? AND id_estado_pedido=1");
                psBorradores.setInt(1, idCliente);
                psBorradores.executeUpdate();
                psBorradores.close();

                // Crear siempre un borrador limpio para esta pantalla.
                pst = conn.prepareStatement(
                    "INSERT INTO pedidos (id_cliente, id_estado_pedido, id_tipo_vehiculo_solicitado, id_metodo_pago, fecha_hora_envio, origen_ciudad, origen_barrio, origen_gps, destino_ciudad, destino_barrio, destino_gps, precio_estimado) " +
                    "VALUES (?, 1, ?, ?, ?::timestamp, ?, ?, ?, ?, ?, ?, ?)"
                );
                pst.setInt(1, idCliente);
                pst.setInt(2, idTipoVehiculo);
                pst.setInt(3, idMetodoPago);
                pst.setString(4, fechaHoraEnvio);
                pst.setInt(5, origenCiudad);
                pst.setInt(6, origenBarrio);
                pst.setString(7, origenGps);
                pst.setInt(8, destinoCiudad);
                pst.setInt(9, destinoBarrio);
                pst.setString(10, destinoGps);
                pst.setDouble(11, precioEstimado);
                pst.executeUpdate();

                rsId = st.executeQuery("SELECT currval('pedidos_id_pedido_seq')");
                if (rsId.next()) idPedido = rsId.getInt(1);
                esNuevoPedido = true;
            }

            CargaChecklistService.validarPedidoEditable(conn,idPedido,idClienteSesion);
            if(cantidad<=0||descripcion.trim().isEmpty()||descripcion.trim().length()>1000)throw new Exception("Indica cantidad positiva y una descripción de hasta 1000 caracteres.");

            // Guardar el detalle de forma ATÓMICA.
            // Si el mismo tipo de carga ya existe, se suma la cantidad y se concatena la nueva
            // descripción en la MISMA fila. PostgreSQL devuelve exactamente lo que quedó guardado.
            String detalleTexto = cantidad + " x " + descripcion.trim();
            int idDetalle = 0;
            int cantidadTotal = 0;
            String descripcionCompleta = "";
            String operacion;

            pst = conn.prepareStatement(
                "UPDATE pedidos_detalle_carga " +
                "SET cantidad = cantidad + ?, " +
                "    descripciones = CASE " +
                "        WHEN COALESCE(BTRIM(descripciones), '') = '' THEN ? " +
                "        ELSE descripciones || E'\\n' || ? " +
                "    END " +
                "WHERE id_pedido = ? AND id_tipo_carga = ? " +
                "RETURNING id_pedido_detalle_carga, cantidad, descripciones"
            );
            pst.setInt(1, cantidad);
            pst.setString(2, detalleTexto);
            pst.setString(3, detalleTexto);
            pst.setInt(4, idPedido);
            pst.setInt(5, idTipoCarga);
            rs = pst.executeQuery();

            if (rs.next()) {
                idDetalle = rs.getInt("id_pedido_detalle_carga");
                cantidadTotal = rs.getInt("cantidad");
                descripcionCompleta = rs.getString("descripciones");
                if (descripcionCompleta == null) descripcionCompleta = "";
                operacion = "update";
            } else {
                try { rs.close(); } catch (Exception ignore) {}
                try { pst.close(); } catch (Exception ignore) {}

                pst = conn.prepareStatement(
                    "INSERT INTO pedidos_detalle_carga (id_pedido, id_tipo_carga, cantidad, descripciones) " +
                    "VALUES (?, ?, ?, ?) " +
                    "RETURNING id_pedido_detalle_carga, cantidad, descripciones"
                );
                pst.setInt(1, idPedido);
                pst.setInt(2, idTipoCarga);
                pst.setInt(3, cantidad);
                pst.setString(4, detalleTexto);
                rs = pst.executeQuery();

                if (rs.next()) {
                    idDetalle = rs.getInt("id_pedido_detalle_carga");
                    cantidadTotal = rs.getInt("cantidad");
                    descripcionCompleta = rs.getString("descripciones");
                    if (descripcionCompleta == null) descripcionCompleta = "";
                }
                operacion = "insert";
            }

            String nombreTipoCarga = "";
            rs = st.executeQuery("SELECT nombre_carga FROM tipos_carga WHERE id_tipo_carga = " + idTipoCarga);
            if (rs.next()) nombreTipoCarga = rs.getString("nombre_carga");

            CargaChecklistService.registrarArticuloDeclarado(conn,idPedido,idClienteSesion,idTipoCarga,cantidad,descripcion);
            conn.commit();
            out.print("{"
                + "\"estado\":\"ok\","
                + "\"idPedido\":" + idPedido + ","
                + "\"esNuevoPedido\":" + esNuevoPedido + ","
                + "\"idDetalle\":" + idDetalle + ","
                + "\"operacion\":\"" + operacion + "\","
                + "\"cantidadAgregada\":" + cantidad + ","
                + "\"cantidadTotal\":" + cantidadTotal + ","
                + "\"idTipoCarga\":" + idTipoCarga + ","
                + "\"nombreTipoCarga\":\"" + escapeJson(nombreTipoCarga) + "\","
                + "\"descripcion\":\"" + escapeJson(descripcion) + "\","
                + "\"descripcionCompleta\":\"" + escapeJson(descripcionCompleta) + "\""
                + "}");

        } catch (Exception e) {
            try{conn.rollback();}catch(Exception ignored){}
            out.print("{\"estado\":\"error\",\"mensaje\":\"" + escapeJson(e.getMessage()) + "\"}");
        }
    }

    // Quitar un tipo del borrador y sus articulos fisicos de forma conjunta.
    else if ("eliminardetalle".equals(tipoop)) {
        response.setContentType("application/json;charset=UTF-8");
        try {
            conn.setAutoCommit(false);
            int idDetalle=Integer.parseInt(request.getParameter("iddetalle"));int idPedido=0,idTipo=0;
            try(PreparedStatement pd=conn.prepareStatement("SELECT d.id_pedido,d.id_tipo_carga FROM pedidos_detalle_carga d JOIN pedidos p ON p.id_pedido=d.id_pedido WHERE d.id_pedido_detalle_carga=? AND p.id_cliente=? AND p.id_estado_pedido=1")){
                pd.setInt(1,idDetalle);pd.setInt(2,idClienteSesion);try(ResultSet rd=pd.executeQuery()){if(!rd.next())throw new Exception("El detalle no pertenece a un borrador propio.");idPedido=rd.getInt(1);idTipo=rd.getInt(2);}
            }
            CargaChecklistService.validarPedidoEditable(conn,idPedido,idClienteSesion);
            try(PreparedStatement pd=conn.prepareStatement("DELETE FROM pedido_articulos_carga WHERE id_pedido=? AND id_tipo_carga=?")){pd.setInt(1,idPedido);pd.setInt(2,idTipo);pd.executeUpdate();}
            try(PreparedStatement pd=conn.prepareStatement("DELETE FROM pedidos_detalle_carga WHERE id_pedido_detalle_carga=?")){pd.setInt(1,idDetalle);if(pd.executeUpdate()!=1)throw new Exception("El detalle ya no está disponible.");}
            conn.commit();out.print("{\"estado\":\"ok\"}");
        }catch(Exception e){try{conn.rollback();}catch(Exception ignored){}out.print("{\"estado\":\"error\",\"mensaje\":\""+escapeJson(e.getMessage())+"\"}");}
    }

    // Confirmar pedido (pasa a solicitado).
    // Confirmar pedido (pasa a solicitado y guarda precio).
else if ("confirmarpedido".equals(tipoop)) {
    response.setContentType("application/json;charset=UTF-8");
    try {
        conn.setAutoCommit(false);
        int idPedido = Integer.parseInt(request.getParameter("idpedido"));
        String precioStr = request.getParameter("precio_estimado");
        
        double precioEstimado = 0;
        if (precioStr != null && !precioStr.isEmpty()) {
            precioEstimado = Double.parseDouble(precioStr);
        }

        CargaChecklistService.asegurarArticulos(conn,idPedido,idClienteSesion);

        // Antes de publicar la solicitud debe existir al menos un vehículo capaz de cubrir TODOS los tipos de carga.
        pst = conn.prepareStatement("SELECT COUNT(*) FROM pedidos p JOIN vehiculos v ON v.id_tipo_vehiculo=p.id_tipo_vehiculo_solicitado WHERE p.id_pedido=? AND p.id_cliente=? AND NOT EXISTS (SELECT 1 FROM (SELECT DISTINCT id_tipo_carga FROM pedidos_detalle_carga WHERE id_pedido=p.id_pedido) req WHERE NOT EXISTS (SELECT 1 FROM vehiculo_tipos_carga vtc WHERE vtc.id_vehiculo=v.id_vehiculo AND vtc.id_tipo_carga=req.id_tipo_carga))");
        pst.setInt(1,idPedido); pst.setInt(2,idClienteSesion); rs=pst.executeQuery(); rs.next(); int compatibles=rs.getInt(1); rs.close();pst.close();
        if(compatibles<=0) throw new Exception("No hay vehículos disponibles que sean compatibles con todos los tipos de carga de este pedido. Modifica el tipo de vehículo o la carga antes de solicitarlo.");

        int idEstadoSolicitado = 2; // valor por defecto
        try {
            rs = st.executeQuery("SELECT id_estado_pedido FROM estados_pedido WHERE UPPER(nombre_estado) = 'SOLICITADO'");
            if (rs.next()) idEstadoSolicitado = rs.getInt("id_estado_pedido");
        } catch (Exception ignore) {}

        // ACTUALIZAR ESTADO, PRECIO Y FORZAR TRANSFERENCIA BANCARIA
        int idMetodoPago = obtenerMetodoTransferencia(conn);
        pst = conn.prepareStatement("UPDATE pedidos SET id_estado_pedido = ?, precio_estimado = ?, id_metodo_pago = ? WHERE id_pedido = ?");
        pst.setInt(1, idEstadoSolicitado);
        pst.setDouble(2, precioEstimado);
        pst.setInt(3, idMetodoPago);
        pst.setInt(4, idPedido);
        pst.executeUpdate();

        conn.commit();
        out.print("{\"estado\":\"ok\"}");
    } catch (Exception e) {
        try{conn.rollback();}catch(Exception ignored){}
        out.print("{\"estado\":\"error\",\"mensaje\":\"" + escapeJson(e.getMessage()) + "\"}");
        e.printStackTrace();
    }
}else if ("cancelarpedido".equals(tipoop)) {
    response.setContentType("application/json;charset=UTF-8");
    try{
        conn.setAutoCommit(false);String parametro=request.getParameter("idpedido");
        if(parametro!=null&&!parametro.isEmpty()){
            int pedidoBorrar=Integer.parseInt(parametro);CargaChecklistService.validarPedidoEditable(conn,pedidoBorrar,idClienteSesion);
            try(PreparedStatement pd=conn.prepareStatement("DELETE FROM pedidos_detalle_carga WHERE id_pedido=?")){pd.setInt(1,pedidoBorrar);pd.executeUpdate();}
            try(PreparedStatement pd=conn.prepareStatement("DELETE FROM pedidos WHERE id_pedido=? AND id_cliente=? AND id_estado_pedido=1")){pd.setInt(1,pedidoBorrar);pd.setInt(2,idClienteSesion);if(pd.executeUpdate()!=1)throw new Exception("El borrador ya no está disponible.");}
        }
        conn.commit();out.print("{\"estado\":\"ok\"}");
    }catch(Exception e){try{conn.rollback();}catch(Exception ignored){}out.print("{\"estado\":\"error\",\"mensaje\":\""+escapeJson(e.getMessage())+"\"}");}
}
// Cada peticion termina su conexion, tambien cuando un formulario anterior fallo.
try{if(conn!=null&&!conn.isClosed())conn.close();}catch(Exception ignored){}

%>