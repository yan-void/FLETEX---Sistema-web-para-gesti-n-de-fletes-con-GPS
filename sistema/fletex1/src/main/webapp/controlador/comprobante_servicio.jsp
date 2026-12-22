<%@page contentType="application/pdf" pageEncoding="UTF-8"%>
<%@page import="net.sf.jasperreports.engine.*"%>
<%@page import="java.sql.*"%>
<%@page import="java.util.*"%>
<%@page import="java.io.*"%>
<%@page import="java.math.BigDecimal"%>
<%!
    private String numeroALetras(long n) {
        if (n == 0) return "CERO";
        if (n < 0) return "MENOS " + numeroALetras(-n);
        if (n < 30) {
            String[] u = {"", "UNO", "DOS", "TRES", "CUATRO", "CINCO", "SEIS", "SIETE", "OCHO", "NUEVE",
                "DIEZ", "ONCE", "DOCE", "TRECE", "CATORCE", "QUINCE", "DIECISEIS", "DIECISIETE", "DIECIOCHO", "DIECINUEVE",
                "VEINTE", "VEINTIUNO", "VEINTIDOS", "VEINTITRES", "VEINTICUATRO", "VEINTICINCO", "VEINTISEIS", "VEINTISIETE", "VEINTIOCHO", "VEINTINUEVE"};
            return u[(int)n];
        }
        if (n < 100) {
            String[] d = {"", "", "", "TREINTA", "CUARENTA", "CINCUENTA", "SESENTA", "SETENTA", "OCHENTA", "NOVENTA"};
            long dec = n / 10, res = n % 10;
            return d[(int)dec] + (res == 0 ? "" : " Y " + numeroALetras(res));
        }
        if (n == 100) return "CIEN";
        if (n < 1000) {
            String[] c = {"", "CIENTO", "DOSCIENTOS", "TRESCIENTOS", "CUATROCIENTOS", "QUINIENTOS", "SEISCIENTOS", "SETECIENTOS", "OCHOCIENTOS", "NOVECIENTOS"};
            long cen = n / 100, res = n % 100;
            return c[(int)cen] + (res == 0 ? "" : " " + numeroALetras(res));
        }
        if (n < 1000000) {
            long miles = n / 1000, res = n % 1000;
            String pref = miles == 1 ? "MIL" : numeroALetras(miles) + " MIL";
            return pref + (res == 0 ? "" : " " + numeroALetras(res));
        }
        if (n < 1000000000000L) {
            long millones = n / 1000000, res = n % 1000000;
            String pref = millones == 1 ? "UN MILLON" : numeroALetras(millones) + " MILLONES";
            return pref + (res == 0 ? "" : " " + numeroALetras(res));
        }
        return String.valueOf(n);
    }
%>
<%
Connection cn=null;PreparedStatement ps=null;ResultSet rs=null;
try{
    HttpSession sesion=request.getSession(false);
    if(sesion==null || sesion.getAttribute("id")==null){response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(401);out.print("Debes iniciar sesión para ver la factura.");return;}
    if(Boolean.TRUE.equals(sesion.getAttribute("es_admin"))){response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(403);out.print("La factura del cliente no está disponible para la cuenta administradora.");return;}
    String modo=sesion.getAttribute("modo_actual")!=null?String.valueOf(sesion.getAttribute("modo_actual")):"CLIENTE";
    if(!"CLIENTE".equals(modo)){response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(403);out.print("Esta factura está disponible únicamente en modo cliente.");return;}

    String idPedidoParam=request.getParameter("idpedido");
    if(idPedidoParam==null || idPedidoParam.trim().isEmpty()){response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(400);out.print("Falta el id del pedido.");return;}
    int idPedido=Integer.parseInt(idPedidoParam);int idUsuario=Integer.parseInt(sesion.getAttribute("id").toString());

    Class.forName("org.postgresql.Driver");cn=com.mycompany.fletex1.util.ConexionDB.getConnection();

    ps=cn.prepareStatement(
      "SELECT f.id_factura,f.id_cliente,f.numero_factura,f.total,f.estado AS estado_factura,"+
      "t.numero_timbrado,t.fecha_inicio,t.fecha_fin,"+
      "COALESCE(TRIM(u.documento),'') AS cliente_documento " +
      "FROM facturas f JOIN timbrados t ON t.id_timbrado=f.id_timbrado JOIN usuarios u ON u.id_usuario=f.id_cliente " +
      "WHERE f.id_pedido=? AND f.estado='EMITIDA' ORDER BY f.id_factura DESC LIMIT 1"
    );
    ps.setInt(1,idPedido);rs=ps.executeQuery();
    if(!rs.next()){
      response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(409);
      out.print("Este pedido todavía no tiene una factura emitida. Las facturas se generan al confirmar el pago.");return;
    }
    int idFactura=rs.getInt("id_factura");int idCliente=rs.getInt("id_cliente");String numeroFactura=rs.getString("numero_factura");BigDecimal total=rs.getBigDecimal("total");String estadoFactura=rs.getString("estado_factura");
    String timbrado=rs.getString("numero_timbrado");java.sql.Date timbradoInicio=rs.getDate("fecha_inicio"),timbradoFin=rs.getDate("fecha_fin");
    String clienteDocumento=rs.getString("cliente_documento");
    rs.close();ps.close();rs=null;ps=null;

    if(idUsuario!=idCliente){response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(403);out.print("Esta factura pertenece exclusivamente al cliente del pedido.");return;}
    if(!"EMITIDA".equals(estadoFactura)){response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(409);out.print("La factura no se encuentra en estado EMITIDA.");return;}

    ps=cn.prepareStatement(
      "SELECT razon_social,nombre_fantasia,ruc,actividad_economica,direccion,ciudad,telefono,correo " +
      "FROM datos_fiscales_fletex WHERE activo=true ORDER BY id_datos_fiscales DESC LIMIT 1"
    );
    rs=ps.executeQuery();if(!rs.next()){response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(409);out.print("No existen datos fiscales activos de FLETEX.");return;}
    String razon=rs.getString("razon_social"),fantasia=rs.getString("nombre_fantasia"),empresaRuc=rs.getString("ruc"),actividad=rs.getString("actividad_economica"),direccion=rs.getString("direccion"),ciudad=rs.getString("ciudad"),telefono=rs.getString("telefono"),correo=rs.getString("correo");
    rs.close();ps.close();rs=null;ps=null;

    String empresaNombre=(fantasia!=null&&!fantasia.trim().isEmpty())?fantasia.trim():razon;
    String empresaDireccion=(direccion==null?"":direccion.trim()) + ((ciudad!=null&&!ciudad.trim().isEmpty())?((direccion!=null&&!direccion.trim().isEmpty()?" - ":"")+ciudad.trim()):"");
    java.text.SimpleDateFormat df=new java.text.SimpleDateFormat("dd/MM/yyyy");
    String totalLetras=numeroALetras(total==null?0L:total.longValue())+" GUARANIES";

    String jrxmlPath=application.getRealPath("/reportes/comprobante_servicio.jrxml");
    JasperReport reporte=com.mycompany.fletex1.util.ReporteJasperUtil.cargarOCompilar(jrxmlPath);
    Map<String,Object> parametros=new HashMap<String,Object>(); parametros.put("LOGO_HORIZONTAL",application.getRealPath("/dist/img/fletex/fletex-horizontal.png")); parametros.put("LOGO_ISOTIPO",application.getRealPath("/dist/img/fletex/fletex-isotipo.png")); parametros.put("LOGO_PRINCIPAL",application.getRealPath("/dist/img/fletex/fletex-logo.png"));
    parametros.put("ID_FACTURA",idFactura);
    parametros.put("EMPRESA_NOMBRE",empresaNombre==null?"FLETEX":empresaNombre);
    parametros.put("EMPRESA_RUC",empresaRuc==null?"":empresaRuc);
    parametros.put("EMPRESA_ACTIVIDAD",actividad==null?"":actividad);
    parametros.put("EMPRESA_DIRECCION",empresaDireccion);
    parametros.put("EMPRESA_CORREO",correo==null?"":correo);
    parametros.put("EMPRESA_TELEFONO",telefono==null?"":telefono);
    parametros.put("TIMBRADO_NUMERO",timbrado==null?"":timbrado);
    parametros.put("TIMBRADO_INICIO",timbradoInicio==null?"":df.format(timbradoInicio));
    parametros.put("TIMBRADO_FIN",timbradoFin==null?"":df.format(timbradoFin));
    parametros.put("FACTURA_NUMERO",numeroFactura);
    parametros.put("CLIENTE_TIPO_DOCUMENTO","Documento");
    parametros.put("CLIENTE_DOCUMENTO",clienteDocumento==null?"":clienteDocumento);
    parametros.put("TOTAL_LETRAS",totalLetras);

    byte[] pdf=JasperRunManager.runReportToPdf(reporte,parametros,cn);
    response.reset();response.setContentType("application/pdf");response.setHeader("Content-Disposition","inline; filename=Fletex_Factura_"+numeroFactura.replace('-','_')+".pdf");response.setContentLength(pdf.length);
    OutputStream salida=response.getOutputStream();salida.write(pdf);salida.flush();salida.close();
}catch(Exception e){e.printStackTrace();try{response.reset();response.setContentType("text/plain;charset=UTF-8");response.setStatus(500);out.print("Error al generar la factura: "+(e.getMessage()==null?e.toString():e.getMessage()));}catch(Exception ignored){}}
finally{try{if(rs!=null)rs.close();}catch(Exception ignored){}try{if(ps!=null)ps.close();}catch(Exception ignored){}try{if(cn!=null&&!cn.isClosed())cn.close();}catch(Exception ignored){}}
%>
