package com.mycompany.fletex1.util;

import java.sql.*;
import java.util.*;

/** Registro fisico de articulos, separado de los detalles y precios facturados. */
public final class CargaChecklistService {
    private CargaChecklistService() {}

    public static final class Pedido {
        public int id, cliente, chofer, estado;
        public Timestamp inicio, fin, checklistOrigen, checklistDestino;
        public final List<Articulo> articulos = new ArrayList<Articulo>();
    }
    public static final class Articulo {
        public int id, tipo, declarada, cargada, entregada;
        public String nombreTipo, descripcion, origen, destino, obsOrigen, obsDestino;
        public String conformidad, obsCliente, faseAlta;
        public boolean adicional, historico;
    }
    public static final class Revision {
        public final int id, cantidad;
        public final String estado, observacion;
        public Revision(int id, String estado, int cantidad, String observacion) {
            this.id=id; this.estado=estado; this.cantidad=cantidad;
            this.observacion=observacion==null?"":observacion.trim();
        }
    }
    public static final class ChecklistPendienteException extends Exception {
        public final String fase;
        ChecklistPendienteException(String fase, String mensaje) { super(mensaje);this.fase=fase; }
    }

    private static Pedido pedido(Connection cn, int idPedido, boolean bloquear) throws Exception {
        try (PreparedStatement ps=cn.prepareStatement(
                "SELECT id_pedido,id_cliente,id_chofer,id_estado_pedido,fecha_inicio_envio,fecha_fin_envio,"
                +"fecha_checklist_origen,fecha_checklist_destino FROM pedidos WHERE id_pedido=?"+(bloquear?" FOR UPDATE":""))) {
            ps.setInt(1,idPedido);
            try(ResultSet rs=ps.executeQuery()) {
                if(!rs.next())throw new Exception("El envío no existe.");
                Pedido p=new Pedido(); p.id=rs.getInt(1);p.cliente=rs.getInt(2);p.chofer=rs.getInt(3);p.estado=rs.getInt(4);
                p.inicio=rs.getTimestamp(5);p.fin=rs.getTimestamp(6);p.checklistOrigen=rs.getTimestamp(7);p.checklistDestino=rs.getTimestamp(8);
                return p;
            }
        }
    }
    private static void chofer(Pedido p,int idChofer) throws Exception {
        if(p.chofer!=idChofer||idChofer<=0)throw new Exception("Este envío no pertenece al chofer autenticado.");
    }
    public static void validarPedidoEditable(Connection cn,int idPedido,int idCliente) throws Exception {
        Pedido p=pedido(cn,idPedido,true);
        if(p.cliente!=idCliente||p.estado!=1)throw new Exception("Solo puedes modificar un borrador propio de pedido.");
    }

    public static void registrarArticuloDeclarado(Connection cn,int idPedido,int idCliente,int tipo,int cantidad,String descripcion) throws Exception {
        validarPedidoEditable(cn,idPedido,idCliente);
        if(cantidad<=0||descripcion==null||descripcion.trim().isEmpty()||descripcion.trim().length()>1000)
            throw new Exception("Indica una cantidad positiva y una descripción de hasta 1000 caracteres.");
        try(PreparedStatement ps=cn.prepareStatement("INSERT INTO pedido_articulos_carga (id_pedido,id_tipo_carga,cantidad_declarada,descripcion,id_registra) VALUES (?,?,?,?,?)")) {
            ps.setInt(1,idPedido);ps.setInt(2,tipo);ps.setInt(3,cantidad);ps.setString(4,descripcion.trim());ps.setInt(5,idCliente);ps.executeUpdate();
        }
        try(PreparedStatement ps=cn.prepareStatement("UPDATE pedidos SET carga_articulos_inicializada=TRUE WHERE id_pedido=?")) {
            ps.setInt(1,idPedido);ps.executeUpdate();
        }
    }

    // Compatibilidad con pedidos creados por formularios anteriores a V72.
    public static void asegurarArticulos(Connection cn,int idPedido,int idCliente) throws Exception {
        validarPedidoEditable(cn,idPedido,idCliente);
        try(PreparedStatement ps=cn.prepareStatement(
                "INSERT INTO pedido_articulos_carga (id_pedido,id_tipo_carga,cantidad_declarada,descripcion,id_registra,agrupado_historico) "
                +"SELECT d.id_pedido,d.id_tipo_carga,d.cantidad,COALESCE(d.descripciones,''),?,TRUE FROM pedidos_detalle_carga d "
                +"WHERE d.id_pedido=? AND NOT EXISTS (SELECT 1 FROM pedido_articulos_carga a WHERE a.id_pedido=d.id_pedido AND a.id_tipo_carga=d.id_tipo_carga)")) {
            ps.setInt(1,idCliente);ps.setInt(2,idPedido);ps.executeUpdate();
        }
        try(PreparedStatement ps=cn.prepareStatement("UPDATE pedidos SET carga_articulos_inicializada=TRUE WHERE id_pedido=?")) {
            ps.setInt(1,idPedido);ps.executeUpdate();
        }
    }

    private static void articulos(Connection cn,Pedido p,boolean bloquear) throws SQLException {
        try(PreparedStatement ps=cn.prepareStatement(
                "SELECT a.*,tc.nombre_carga FROM pedido_articulos_carga a JOIN tipos_carga tc ON tc.id_tipo_carga=a.id_tipo_carga "
                +"WHERE a.id_pedido=? ORDER BY a.id_articulo"+(bloquear?" FOR UPDATE OF a":""))) {
            ps.setInt(1,p.id);
            try(ResultSet rs=ps.executeQuery()) { while(rs.next()) {
                Articulo a=new Articulo();a.id=rs.getInt("id_articulo");a.tipo=rs.getInt("id_tipo_carga");a.nombreTipo=rs.getString("nombre_carga");
                a.descripcion=rs.getString("descripcion");a.declarada=rs.getInt("cantidad_declarada");
                a.cargada=rs.getInt("cantidad_cargada");a.entregada=rs.getInt("cantidad_entregada");
                a.origen=rs.getString("estado_origen");a.destino=rs.getString("estado_destino");
                a.obsOrigen=rs.getString("observacion_origen");a.obsDestino=rs.getString("observacion_destino");
                a.adicional=rs.getBoolean("es_adicional");a.historico=rs.getBoolean("agrupado_historico");a.faseAlta=rs.getString("fase_alta");
                a.conformidad=rs.getString("conformidad_cliente");a.obsCliente=rs.getString("observacion_cliente");p.articulos.add(a);
            }}
        }
    }
    public static Pedido cargarParaChofer(Connection cn,int idPedido,int idChofer) throws Exception {
        Pedido p=pedido(cn,idPedido,false);chofer(p,idChofer);articulos(cn,p,false);return p;
    }
    public static Pedido cargarParaConsulta(Connection cn,int idPedido,int idUsuario,boolean admin,boolean modoChofer) throws Exception {
        Pedido p=pedido(cn,idPedido,false);
        if(!admin&&(modoChofer?p.chofer!=idUsuario:p.cliente!=idUsuario))throw new Exception("No tienes acceso al detalle de este envío.");
        articulos(cn,p,false);return p;
    }

    private static Map<Integer,Revision> revisiones(List<Revision> lista,Pedido p) throws Exception {
        if(lista==null||lista.size()!=p.articulos.size()||lista.isEmpty())throw new Exception("Revisa todos los artículos del checklist.");
        Map<Integer,Revision> mapa=new HashMap<Integer,Revision>();
        for(Revision r:lista) {
            if(r==null||mapa.put(r.id,r)!=null)throw new Exception("El checklist contiene artículos repetidos.");
            if(r.observacion.length()>1000)throw new Exception("Las observaciones pueden tener hasta 1000 caracteres.");
        }
        for(Articulo a:p.articulos)if(!mapa.containsKey(a.id))throw new Exception("El checklist cambió. Recarga y revisa todos los artículos.");
        return mapa;
    }
    public static void validarOrigen(Articulo a,Revision r) throws Exception {
        if("CARGADO".equals(r.estado)) {
            if(r.cantidad<=0||r.cantidad>a.declarada)throw new Exception("La cantidad cargada debe estar entre 1 y la cantidad declarada.");
            if(r.cantidad<a.declarada&&r.observacion.length()<5)throw new Exception("Explica por qué se cargó una cantidad menor a la declarada.");
        } else if("NO_CARGADO".equals(r.estado)) {
            if(r.cantidad!=0||r.observacion.length()<5)throw new Exception("Para un objeto no cargado indica cantidad 0 y explica el motivo.");
        } else throw new Exception("Selecciona Cargado o No se cargó para cada artículo.");
    }
    public static void validarDestino(Articulo a,Revision r) throws Exception {
        if(r.cantidad<0||r.cantidad>a.cargada)throw new Exception("La cantidad entregada no puede superar la cargada.");
        if(a.cargada==0) {
            if(!"NO_TRANSPORTADO".equals(r.estado)||r.cantidad!=0)throw new Exception("Un artículo no cargado debe quedar como No transportado.");
            return;
        }
        if("ENTREGADO_BIEN".equals(r.estado)) {
            if(r.cantidad!=a.cargada)throw new Exception("Si faltan objetos debes registrar Faltante al entregar.");
        } else if("ENTREGADO_DANADO".equals(r.estado)) {
            if(r.cantidad<=0||r.observacion.length()<5)throw new Exception("Indica lo entregado y describe el daño observado.");
        } else if("FALTANTE".equals(r.estado)) {
            if(r.cantidad>=a.cargada||r.observacion.length()<5)throw new Exception("Registra la cantidad que llegó y explica el faltante.");
        } else if("NO_TRANSPORTADO".equals(r.estado)&&"SIN_VERIFICAR".equals(a.origen)) {
            if(r.cantidad!=0||r.observacion.length()<5)throw new Exception("Explica por qué este detalle histórico no se transportó.");
        } else throw new Exception("Indica el resultado de la entrega de cada artículo.");
    }

    public static void guardar(Connection cn,int idPedido,int idChofer,String fase,List<Revision> lista) throws Exception {
        Pedido p=pedido(cn,idPedido,true);chofer(p,idChofer);
        boolean origen="ORIGEN".equals(fase);
        if(!origen&&!"DESTINO".equals(fase))throw new Exception("Fase de checklist no válida.");
        if(origen?(p.estado!=5||p.inicio!=null):(p.estado!=8||p.fin!=null))throw new Exception("El checklist ya está cerrado o el envío no está en la etapa indicada.");
        articulos(cn,p,true);Map<Integer,Revision> mapa=revisiones(lista,p);
        for(Articulo a:p.articulos) {if(origen)validarOrigen(a,mapa.get(a.id));else validarDestino(a,mapa.get(a.id));}
        String sql=origen?"UPDATE pedido_articulos_carga SET estado_origen=?,cantidad_cargada=?,observacion_origen=?,fecha_origen=CURRENT_TIMESTAMP WHERE id_articulo=? AND id_pedido=?"
                :"UPDATE pedido_articulos_carga SET estado_destino=?,cantidad_entregada=?,observacion_destino=?,fecha_destino=CURRENT_TIMESTAMP WHERE id_articulo=? AND id_pedido=?";
        try(PreparedStatement ps=cn.prepareStatement(sql)) {
            for(Articulo a:p.articulos) {Revision r=mapa.get(a.id);ps.setString(1,r.estado);ps.setInt(2,r.cantidad);ps.setString(3,r.observacion);ps.setInt(4,a.id);ps.setInt(5,p.id);ps.addBatch();}
            ps.executeBatch();
        }
        try(PreparedStatement ps=cn.prepareStatement("UPDATE pedidos SET "+(origen?"fecha_checklist_origen":"fecha_checklist_destino")+"=CURRENT_TIMESTAMP WHERE id_pedido=?")) {
            ps.setInt(1,p.id);ps.executeUpdate();
        }
    }
    public static void exigirCompleto(Connection cn,int idPedido,int idChofer,String fase) throws Exception {
        Pedido p=pedido(cn,idPedido,true);chofer(p,idChofer);articulos(cn,p,false);
        boolean origen="ORIGEN".equals(fase),completo=!(p.articulos.isEmpty())&&(origen?p.checklistOrigen!=null:p.checklistDestino!=null);
        if(origen?(p.estado!=5||p.inicio!=null):(p.estado!=8||p.fin!=null))throw new Exception("El envío ya no está en la etapa indicada o su entrega ya fue finalizada.");
        int cargados=0;
        for(Articulo a:p.articulos) {
            if(origen?("PENDIENTE".equals(a.origen)||"SIN_VERIFICAR".equals(a.origen)):"PENDIENTE".equals(a.destino))completo=false;
            if(a.cargada>0)cargados++;
        }
        if(!completo)throw new ChecklistPendienteException(fase,origen?"Completa el checklist de carga antes de iniciar el envío.":"Completa el checklist de entrega antes de finalizar el envío.");
        if(origen&&cargados==0)throw new Exception("No hay objetos cargados para iniciar el envío. Revisa el checklist o cancela el servicio.");
    }

    public static void agregarAdicional(Connection cn,int idPedido,int idChofer,int tipo,int cantidad,String descripcion,String motivo) throws Exception {
        Pedido p=pedido(cn,idPedido,true);chofer(p,idChofer);
        if((p.estado!=5&&p.estado!=8)||p.fin!=null)throw new Exception("Solo puedes declarar carga adicional en origen o antes de cerrar la entrega.");
        if(cantidad<=0||descripcion==null||descripcion.trim().isEmpty()||descripcion.trim().length()>1000||motivo==null||motivo.trim().length()<5||motivo.length()>1000)
            throw new Exception("Completa cantidad, descripción y una observación sobre la carga adicional.");
        if(!FacturaAnulacionService.cargarTiposCargaCompatibles(cn,p.id).containsKey(tipo))throw new Exception("El vehículo asignado no admite ese tipo de carga.");
        try(PreparedStatement ps=cn.prepareStatement(
                "INSERT INTO pedido_articulos_carga (id_pedido,id_tipo_carga,cantidad_declarada,descripcion,es_adicional,fase_alta,id_registra,"
                +"estado_origen,cantidad_cargada,observacion_origen,fecha_origen,conformidad_cliente) VALUES (?,?,?,?,TRUE,?,?,'CARGADO',?,?,CURRENT_TIMESTAMP,'PENDIENTE')")) {
            ps.setInt(1,p.id);ps.setInt(2,tipo);ps.setInt(3,cantidad);ps.setString(4,descripcion.trim());ps.setString(5,p.estado==5?"ORIGEN":"DESTINO");
            ps.setInt(6,idChofer);ps.setInt(7,cantidad);ps.setString(8,motivo.trim());ps.executeUpdate();
        }
        try(PreparedStatement ps=cn.prepareStatement("UPDATE pedidos SET fecha_checklist_destino=NULL"+(p.estado==5?",fecha_checklist_origen=NULL":"")+" WHERE id_pedido=?")) {
            ps.setInt(1,p.id);ps.executeUpdate();
        }
    }
    public static void responderAdicional(Connection cn,int idPedido,int idArticulo,int idCliente,String decision,String observacion) throws Exception {
        Pedido p=pedido(cn,idPedido,true);
        if(p.cliente!=idCliente)throw new Exception("Este envío no pertenece al cliente autenticado.");
        if(!"ACEPTADA".equals(decision)&&!"OBJETADA".equals(decision))throw new Exception("Respuesta no válida.");
        String obs=observacion==null?"":observacion.trim();
        if(obs.length()>1000||("OBJETADA".equals(decision)&&obs.length()<5))throw new Exception("Explica brevemente tu objeción a la carga adicional.");
        try(PreparedStatement ps=cn.prepareStatement("UPDATE pedido_articulos_carga SET conformidad_cliente=?,observacion_cliente=?,fecha_conformidad_cliente=CURRENT_TIMESTAMP "
                +"WHERE id_articulo=? AND id_pedido=? AND es_adicional=TRUE AND conformidad_cliente='PENDIENTE'")) {
            ps.setString(1,decision);ps.setString(2,obs);ps.setInt(3,idArticulo);ps.setInt(4,p.id);
            if(ps.executeUpdate()!=1)throw new Exception("La carga adicional ya fue revisada o no pertenece a este envío.");
        }
    }
}
