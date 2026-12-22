<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@page import="java.util.*"%>
<%@page import="com.mycompany.fletex1.util.FacturaAnulacionService"%>
<%@page import="com.mycompany.fletex1.util.ChoferRevisionService"%>
<%
request.setCharacterEncoding("UTF-8");
HttpSession sf=request.getSession(false);
if(sf==null || !"1".equals(String.valueOf(sf.getAttribute("logueado")))){
    response.sendRedirect("../index.jsp");
    return;
}
if(!"POST".equalsIgnoreCase(request.getMethod())){
    response.setStatus(405);
    out.print("Método no permitido.");
    return;
}

Integer idUsuario=null;
try{idUsuario=Integer.valueOf(String.valueOf(sf.getAttribute("id_usuario")));}
catch(Exception e){try{idUsuario=Integer.valueOf(String.valueOf(sf.getAttribute("id")));}catch(Exception ignored){}}
if(idUsuario==null){response.sendRedirect("../index.jsp");return;}

boolean esAdmin=Boolean.TRUE.equals(sf.getAttribute("es_admin"));
String modo=sf.getAttribute("modo_actual")!=null?String.valueOf(sf.getAttribute("modo_actual")):"CLIENTE";
String accion=request.getParameter("accion");
Connection cn=null;
String destino=esAdmin?"../admin_anulaciones_factura.jsp":"../solicitudes_factura.jsp";

try{
    Class.forName("org.postgresql.Driver");
    cn=com.mycompany.fletex1.util.ConexionDB.getConnection();
    cn.setAutoCommit(false);

    // El cliente crea una solicitud sobre una factura propia ya pagada.
    if("crear".equals(accion)){
        if(esAdmin || !"CLIENTE".equals(modo))throw new Exception("Esta operación está disponible únicamente en modo cliente.");
        int idFactura=Integer.parseInt(request.getParameter("id_factura"));
        String tipo=request.getParameter("tipo_solicitud");
        String motivo=request.getParameter("motivo");
        List<FacturaAnulacionService.DetallePropuesto> detalles=new ArrayList<FacturaAnulacionService.DetallePropuesto>();
        if("CORRECCION_DETALLE".equals(tipo)){
            String[] ids=request.getParameterValues("id_tipo_carga");
            String[] cantidades=request.getParameterValues("cantidad");
            String[] descripciones=request.getParameterValues("descripcion");
            if(ids==null || cantidades==null || ids.length!=cantidades.length)throw new Exception("El detalle corregido está incompleto.");
            for(int i=0;i<ids.length;i++){
                int idTipo=Integer.parseInt(ids[i]);
                int cantidad=Integer.parseInt(cantidades[i]);
                String desc=(descripciones!=null && i<descripciones.length)?descripciones[i]:"";
                detalles.add(new FacturaAnulacionService.DetallePropuesto(idTipo,cantidad,desc));
            }
        }
        int idSolicitud=FacturaAnulacionService.crearSolicitud(cn,idFactura,idUsuario,tipo,motivo,detalles);
        cn.commit();
        sf.setAttribute("factura_mensaje","Solicitud #"+idSolicitud+" registrada. Puedes seguir su revisión en el historial.");
        sf.setAttribute("factura_tipo","ok");
        destino="../solicitudes_factura.jsp";
    }

    // El administrador aprueba o rechaza la solicitud inicial.
    else if("resolver".equals(accion)){
        if(!esAdmin)throw new Exception("Operación exclusiva del administrador.");
        int idSolicitud=Integer.parseInt(request.getParameter("id_solicitud"));
        boolean aprobar="aprobar".equals(request.getParameter("decision"));
        String observacion=request.getParameter("observacion_admin");
        FacturaAnulacionService.Resultado r=FacturaAnulacionService.resolverSolicitud(cn,idSolicitud,idUsuario,aprobar,observacion);
        cn.commit();
        sf.setAttribute("factura_mensaje",r.mensaje);
        sf.setAttribute("factura_tipo","ok");
        destino="../admin_anulaciones_factura.jsp";
    }

    // El cliente informa la transferencia cuando la corrección aumenta el total.
    else if("informar_cobro".equals(accion)){
        if(esAdmin || !"CLIENTE".equals(modo))throw new Exception("Operación exclusiva del cliente.");
        int idSolicitud=Integer.parseInt(request.getParameter("id_solicitud"));
        FacturaAnulacionService.informarCobroAdicional(cn,idSolicitud,idUsuario,request.getParameter("referencia"));
        cn.commit();
        sf.setAttribute("factura_mensaje","Transferencia adicional informada. Queda pendiente de verificación por FLETEX.");
        sf.setAttribute("factura_tipo","ok");
        destino="../solicitudes_factura.jsp";
    }

    // El administrador confirma o rechaza la transferencia adicional.
    else if("resolver_cobro".equals(accion)){
        if(!esAdmin)throw new Exception("Operación exclusiva del administrador.");
        int idCobro=Integer.parseInt(request.getParameter("id_cobro"));
        boolean confirmar="confirmar".equals(request.getParameter("decision"));
        FacturaAnulacionService.Resultado r=FacturaAnulacionService.resolverCobroAdicional(cn,idCobro,idUsuario,confirmar);
        cn.commit();
        sf.setAttribute("factura_mensaje",r.mensaje);
        sf.setAttribute("factura_tipo","ok");
        destino="../admin_anulaciones_factura.jsp";
    }

    // El cliente informa la cuenta donde desea recibir una devolución aprobada.
    else if("datos_reembolso".equals(accion)){
        if(esAdmin || !"CLIENTE".equals(modo))throw new Exception("Operación exclusiva del cliente.");
        int idReembolso=Integer.parseInt(request.getParameter("id_reembolso"));
        FacturaAnulacionService.registrarDatosReembolso(cn,idReembolso,idUsuario,request.getParameter("banco"),request.getParameter("numero_cuenta"),request.getParameter("titular"));
        cn.commit();
        sf.setAttribute("factura_mensaje","Datos bancarios guardados. FLETEX ya puede procesar el reembolso.");
        sf.setAttribute("factura_tipo","ok");
        destino="../solicitudes_factura.jsp";
    }

    // El administrador registra la devolución bancaria realizada al cliente.
    else if("marcar_reembolso".equals(accion)){
        if(!esAdmin)throw new Exception("Operación exclusiva del administrador.");
        int idReembolso=Integer.parseInt(request.getParameter("id_reembolso"));
        FacturaAnulacionService.marcarReembolsoRealizado(cn,idReembolso,idUsuario,request.getParameter("referencia"));
        cn.commit();
        sf.setAttribute("factura_mensaje","Reembolso marcado como REALIZADO.");
        sf.setAttribute("factura_tipo","ok");
        destino="../admin_anulaciones_factura.jsp";
    }

    else if("resolver_reintegro".equals(accion)){
        if(!esAdmin)throw new Exception("Operación exclusiva del administrador.");
        String decision=request.getParameter("decision");
        if(!"confirmar".equals(decision)&&!"rechazar".equals(decision))throw new Exception("Selecciona una decisión válida.");
        boolean confirmar="confirmar".equals(decision);
        ChoferRevisionService.resolverReintegro(cn,Integer.parseInt(request.getParameter("id_ajuste")),idUsuario,confirmar,request.getParameter("observacion"));
        cn.commit();sf.setAttribute("factura_mensaje",confirmar?"Devolución del chofer confirmada como recibida por FLETEX.":"Referencia rechazada. El chofer podrá informar una nueva transferencia.");sf.setAttribute("factura_tipo","ok");
        destino="../admin_anulaciones_factura.jsp#ajustesChofer";
    }

    // El administrador registra pagos adicionales a favor del chofer.
    else if("marcar_ajuste_chofer".equals(accion)){
        if(!esAdmin)throw new Exception("Operación exclusiva del administrador.");
        int idAjuste=Integer.parseInt(request.getParameter("id_ajuste"));
        FacturaAnulacionService.marcarAjusteChoferRealizado(cn,idAjuste,idUsuario,request.getParameter("referencia"));
        cn.commit();
        sf.setAttribute("factura_mensaje","Ajuste con el chofer marcado como REALIZADO.");
        sf.setAttribute("factura_tipo","ok");
        destino="../admin_anulaciones_factura.jsp";
    }
    else{
        throw new Exception("Operación de facturación no válida.");
    }
}catch(Exception e){
    try{if(cn!=null)cn.rollback();}catch(Exception ignored){}
    sf.setAttribute("factura_mensaje",e.getMessage()!=null?e.getMessage():"No se pudo procesar la operación.");
    sf.setAttribute("factura_tipo","error");
}finally{
    try{if(cn!=null)cn.close();}catch(Exception ignored){}
}
response.sendRedirect(destino);
%>
