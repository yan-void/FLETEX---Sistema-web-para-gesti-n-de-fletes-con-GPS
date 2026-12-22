package com.mycompany.fletex1.util;

import java.sql.*;

/** Conformidad del transportista y transferencias de devolucion a FLETEX. */
public final class ChoferRevisionService {
    private ChoferRevisionService() {}

    public static void revisarSolicitud(Connection cn,int idSolicitud,int idChofer,String decision,String observacion) throws Exception {
        if(!"CONFORME".equals(decision)&&!"OBJECION".equals(decision))throw new Exception("Indica si estás conforme o presentas una objeción.");
        String obs=observacion==null?"":observacion.trim();
        if(obs.length()<10||obs.length()>2000)throw new Exception("Describe lo ocurrido con entre 10 y 2000 caracteres.");
        try(PreparedStatement ps=cn.prepareStatement("SELECT id_chofer_revisor,estado,revision_chofer FROM solicitudes_anulacion_factura WHERE id_solicitud=? FOR UPDATE")) {
            ps.setInt(1,idSolicitud);
            try(ResultSet rs=ps.executeQuery()) {
                if(!rs.next()||rs.getInt(1)!=idChofer)throw new Exception("La solicitud no está asignada al chofer autenticado.");
                if(!"REVISION_CHOFER".equals(rs.getString(2))||!"PENDIENTE".equals(rs.getString(3)))throw new Exception("Esta solicitud ya fue revisada.");
            }
        }
        try(PreparedStatement ps=cn.prepareStatement("UPDATE solicitudes_anulacion_factura SET estado='PENDIENTE',revision_chofer=?,observacion_chofer=?,fecha_revision_chofer=CURRENT_TIMESTAMP WHERE id_solicitud=? AND estado='REVISION_CHOFER'")) {
            ps.setString(1,decision);ps.setString(2,obs);ps.setInt(3,idSolicitud);
            if(ps.executeUpdate()!=1)throw new Exception("No se pudo guardar la revisión del chofer.");
        }
    }

    public static void informarReintegro(Connection cn,int idAjuste,int idChofer,String referencia) throws Exception {
        String ref=referencia==null?"":referencia.trim();
        if(ref.length()<3||ref.length()>120)throw new Exception("Indica una referencia de transferencia de entre 3 y 120 caracteres.");
        try(PreparedStatement ps=cn.prepareStatement("SELECT id_chofer,tipo,estado FROM ajustes_liquidacion_chofer WHERE id_ajuste=? FOR UPDATE")) {
            ps.setInt(1,idAjuste);
            try(ResultSet rs=ps.executeQuery()) {
                if(!rs.next()||rs.getInt(1)!=idChofer)throw new Exception("El reintegro no pertenece al chofer autenticado.");
                if(!"REINTEGRO".equals(rs.getString(2))||!"PENDIENTE".equals(rs.getString(3)))throw new Exception("Este reintegro ya fue informado, resuelto o reemplazado.");
            }
        }
        String banco,cuenta,titular;
        try(PreparedStatement ps=cn.prepareStatement("SELECT banco,numero_cuenta,titular FROM cuenta_bancaria_fletex WHERE activa=TRUE ORDER BY id_cuenta DESC LIMIT 1");ResultSet rs=ps.executeQuery()) {
            if(!rs.next())throw new Exception("FLETEX debe configurar su cuenta bancaria antes de recibir la devolución.");
            banco=rs.getString(1);cuenta=rs.getString(2);titular=rs.getString(3);
            if(vacio(banco)||vacio(cuenta)||vacio(titular))throw new Exception("La cuenta bancaria de FLETEX está incompleta.");
        }
        try(PreparedStatement ps=cn.prepareStatement("INSERT INTO comprobantes_reintegro_chofer (id_ajuste,id_chofer,referencia,banco_destino,cuenta_destino,titular_destino) VALUES (?,?,?,?,?,?)")) {
            ps.setInt(1,idAjuste);ps.setInt(2,idChofer);ps.setString(3,ref);ps.setString(4,banco);ps.setString(5,cuenta);ps.setString(6,titular);ps.executeUpdate();
        }
        try(PreparedStatement ps=cn.prepareStatement("UPDATE ajustes_liquidacion_chofer SET estado='EN_VERIFICACION' WHERE id_ajuste=? AND estado='PENDIENTE'")) {
            ps.setInt(1,idAjuste);if(ps.executeUpdate()!=1)throw new Exception("No se pudo informar el reintegro.");
        }
    }

    public static void resolverReintegro(Connection cn,int idAjuste,int idAdmin,boolean confirmar,String observacion) throws Exception {
        String obs=observacion==null?"":observacion.trim();
        if(obs.length()>2000||(!confirmar&&obs.length()<5))throw new Exception("Explica por qué se rechaza la referencia del chofer.");
        try(PreparedStatement ps=cn.prepareStatement("SELECT tipo,estado FROM ajustes_liquidacion_chofer WHERE id_ajuste=? FOR UPDATE")) {
            ps.setInt(1,idAjuste);
            try(ResultSet rs=ps.executeQuery()) {
                if(!rs.next()||!"REINTEGRO".equals(rs.getString(1))||!"EN_VERIFICACION".equals(rs.getString(2)))throw new Exception("Este reintegro no está esperando verificación.");
            }
        }
        int idComprobante;String referencia;
        try(PreparedStatement ps=cn.prepareStatement("SELECT id_comprobante,referencia FROM comprobantes_reintegro_chofer WHERE id_ajuste=? AND estado='EN_VERIFICACION' FOR UPDATE")) {
            ps.setInt(1,idAjuste);try(ResultSet rs=ps.executeQuery()) {
                if(!rs.next())throw new Exception("No se encontró la transferencia informada por el chofer.");
                idComprobante=rs.getInt(1);referencia=rs.getString(2);
            }
        }
        try(PreparedStatement ps=cn.prepareStatement("UPDATE comprobantes_reintegro_chofer SET estado=?,fecha_resolucion=CURRENT_TIMESTAMP,id_admin=?,observacion_admin=? WHERE id_comprobante=? AND estado='EN_VERIFICACION'")) {
            ps.setString(1,confirmar?"CONFIRMADO":"RECHAZADO");ps.setInt(2,idAdmin);ps.setString(3,obs);ps.setInt(4,idComprobante);
            if(ps.executeUpdate()!=1)throw new Exception("La transferencia ya fue revisada.");
        }
        try(PreparedStatement ps=cn.prepareStatement(confirmar?
                "UPDATE ajustes_liquidacion_chofer SET estado='REALIZADO',referencia_transferencia=?,fecha_realizado=CURRENT_TIMESTAMP,id_admin_realiza=? WHERE id_ajuste=? AND estado='EN_VERIFICACION'"
                :"UPDATE ajustes_liquidacion_chofer SET estado='PENDIENTE',referencia_transferencia=NULL,fecha_realizado=NULL,id_admin_realiza=NULL WHERE id_ajuste=? AND estado='EN_VERIFICACION'")) {
            if(confirmar) {ps.setString(1,referencia);ps.setInt(2,idAdmin);ps.setInt(3,idAjuste);}else ps.setInt(1,idAjuste);
            if(ps.executeUpdate()!=1)throw new Exception("No se pudo actualizar el reintegro.");
        }
    }
    private static boolean vacio(String s) {return s==null||s.trim().isEmpty();}
}
