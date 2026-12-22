<%@page pageEncoding="UTF-8"%>
<%@include file="header.jsp"%> 

<%
// Verifica la sesión antes de procesar contenido protegido.
if (request.getSession(false) == null || !"1".equals(String.valueOf(request.getSession(false).getAttribute("logueado")))) {
    response.sendRedirect("index.jsp");
    return;
}
%>
<div class="content-wrapper">
    <div class="content-header">
        <div class="container-fluid">
            <div class="row mb-2">
                <div class="col-12 col-sm-6">
                    <h1 class="m-0">
                        <i class="fas fa-taxi"></i> Tipos de Vehículos
                    </h1>
                </div>
                <div class="col-12 col-sm-6">
                    <ol class="breadcrumb float-sm-right">
                        <li class="breadcrumb-item"><a href="dashboard.jsp"><i class="fas fa-home"></i> Inicio</a></li>
                        <li class="breadcrumb-item active">Tipos de Vehículo</li>
                    </ol>
                </div>
            </div>
        </div>
    </div>

    <div class="content">
        <div class="container-fluid">
            <div class="row">
                <div class="col-12">
                    <div class="card card-primary card-outline">
                        <div class="card-header">
                            <h3 class="card-title">
                                <button type="button" class="btn btn-primary" data-toggle="modal" data-target="#exampleModal" onclick="titulo('Nuevo Tipo de Vehículo', 'cargar', 'Guardar')">
                                    <i class="fas fa-plus-circle"></i> Nuevo Tipo de Vehículo
                                </button>
                            </h3>
                            <div class="card-tools">
                                <button type="button" class="btn btn-tool" data-card-widget="collapse">
                                    <i class="fas fa-minus"></i>
                                </button>
                            </div>
                        </div>
                        <div class="card-body">
                            <div class="table-responsive">
                                <table id="tablaDatos" class="table table-bordered table-striped table-hover">
                                    <thead class="bg-primary text-white">
                                        <tr>
                                            <th>ID</th>
                                            <th>NOMBRE TIPO</th>
                                            <th>DESCRIPCIÓN</th>
                                            <th>ACCIÓN</th>
                                        </tr>
                                    </thead>
                                    <tbody id="tbllistado">
                                        <!-- Los datos se cargan vía AJAX -->
                                    </tbody>
                                </table>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>
</div>

<!-- Modal para crear/editar -->
<div class="modal fade" id="exampleModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content">
            <div class="modal-header bg-primary text-white">
                <h5 class="modal-title" id="exampleModalLabel">
                    <i class="fas fa-motorcycle"></i> Título
                </h5>
                <button type="button" class="close text-white" data-dismiss="modal">
                    <span>&times;</span>
                </button>
            </div>
            <div class="modal-body">
                <form id="form">
                    <input type="hidden" id="tipo" name="tipo">
                    <input type="hidden" id="pk" name="pk">
                    
                    <div class="form-group">
                        <label for="nombre_tipo">
                            <i class="fas fa-tag"></i> Nombre del Tipo <span class="text-danger">*</span>
                        </label>
                        <input type="text" class="form-control" id="nombre_tipo" name="nombre_tipo" required 
                               placeholder="Ej: Sedán, Hatchback, SUV, Pickup, Furgón">
                        <small class="text-muted">Ingrese el nombre del tipo de vehículo</small>
                    </div>
                    
                    <div class="form-group">
                        <label for="descripcion">
                            <i class="fas fa-align-left"></i> Descripción
                        </label>
                        <textarea class="form-control" id="descripcion" name="descripcion" rows="3" 
                                  placeholder="Ej: Vehículo con gran carga tracera ideal para llevar cargas grandes"></textarea>
                        <small class="text-muted">Descripción opcional del tipo de vehículo</small>
                    </div>
                </form>
                <div id="mensaje"></div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-secondary" data-dismiss="modal">
                    <i class="fas fa-times"></i> Cancelar
                </button>
                <button type="button" class="btn btn-primary" id="bton">
                    <i class="fas fa-save"></i> Guardar
                </button>
            </div>
        </div>
    </div>
</div>

<!-- Modal para eliminar -->
<div class="modal fade" id="exampleModalE" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content">
            <div class="modal-header bg-danger text-white">
                <h5 class="modal-title">
                    <i class="fas fa-exclamation-triangle"></i> Confirmar Eliminación
                </h5>
                <button type="button" class="close text-white" data-dismiss="modal">
                    <span>&times;</span>
                </button>
            </div>
            <div class="modal-body text-center">
                <i class="fas fa-exclamation-triangle fa-4x text-warning mb-3"></i>
                <input type="hidden" id="pk_e">
                <h5>¿Está seguro que desea eliminar este tipo de vehículo?</h5>
                <p class="text-muted">
                    <i class="fas fa-info-circle"></i> Si hay vehículos asociados a este tipo, no se podrá eliminar.
                </p>
            </div>
            <div id="mensajeEli"></div>
            <div class="modal-footer">
                <button type="button" class="btn btn-secondary" data-dismiss="modal">
                    <i class="fas fa-ban"></i> Cancelar
                </button>
                <button type="button" class="btn btn-danger" id="btton">
                    <i class="fas fa-trash"></i> Eliminar
                </button>
            </div>
        </div>
    </div>
</div>

<style>
    .table-hover tbody tr:hover {
        background-color: rgba(0, 123, 255, 0.08);
        cursor: pointer;
    }
    
    @media (max-width: 768px) {
        .table-responsive {
            font-size: 12px;
        }
        .btn-sm {
            padding: 0.2rem 0.4rem;
        }
        .modal-footer {
            flex-direction: column;
        }
        .modal-footer .btn {
            width: 100%;
            margin: 5px 0;
        }
        .card-header {
            flex-direction: column;
            text-align: center;
        }
        .card-header .btn {
            margin-bottom: 10px;
        }
        .card-tools {
            margin-top: 10px;
        }
        .descripcion-cell {
            max-width: 200px;
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
        }
    }
    
    .badge-tipo {
        background-color: #17a2b8;
        color: white;
        padding: 3px 10px;
        border-radius: 15px;
        font-size: 11px;
    }
    
    .descripcion-cell {
        max-width: 300px;
        white-space: nowrap;
        overflow: hidden;
        text-overflow: ellipsis;
    }
</style>

<script>
// Variable global para el DataTable
var miTabla = null;

$(document).ready(function() {
    // Inicializar DataTable vacío primero
    miTabla = $('#tablaDatos').DataTable({
        "responsive": true,
        "lengthChange": false,
        "autoWidth": false,
        "language": {
            "url": "js/Spanish.json"
        },
        "order": [[0, "desc"]],
        "data": [],
        "columns": [
            { "data": "id" },
            { "data": "nombre" },
            { "data": "descripcion" },
            { "data": "accion" }
        ],
        "columnDefs": [
            { "width": "10%", "targets": 0 },
            { "width": "25%", "targets": 1 },
            { "width": "45%", "targets": 2 },
            { "width": "20%", "targets": 3 }
        ]
    });
    
    // Cargar datos iniciales
    cargarDatos();
});

function titulo(dato, funcion, boton) {
    $("#exampleModalLabel").html('<i class="fas fa-motorcycle"></i> ' + dato);
    $("#tipo").val(funcion);
    $("#bton").html('<i class="fas fa-save"></i> ' + boton);
}

function cargarDatos() {
    $.ajax({
        type: "GET",
        url: "controlador/tipos_vehiculo.jsp",
        data: {tipo: 'listar'},
        dataType: "json",
        success: function(data) {
            if (miTabla) {
                miTabla.clear();
                miTabla.rows.add(data);
                miTabla.draw();
            }
            console.log("Datos cargados: " + data.length + " registros");
        },
        error: function(xhr, status, error) {
            console.error("Error al cargar datos:", error);
            $("#tbllistado").html('<tr><td colspan="4" class="text-center text-danger">Error al cargar los datos</td></tr>');
        }
    });
}

$("#bton").click(function() {
    if (!$("#nombre_tipo").val().trim()) {
        mostrarMensaje("#mensaje", "Ingrese el nombre del tipo de vehículo", "danger");
        $("#nombre_tipo").focus();
        return;
    }
    
    if ($("#nombre_tipo").val().trim().length < 3) {
        mostrarMensaje("#mensaje", "El nombre debe tener al menos 3 caracteres", "danger");
        $("#nombre_tipo").focus();
        return;
    }
    
    $.ajax({
        type: "POST",
        url: "controlador/tipos_vehiculo.jsp",
        data: $("#form").serialize(),
        dataType: "text",
        success: function(response) {
            mostrarMensaje("#mensaje", response, "success");
            setTimeout(function() {
                cargarDatos();  // Recargar tabla
                $('#exampleModal').modal('hide');
                $("#mensaje").html('');
                $("#form")[0].reset();
            }, 1000);
        },
        error: function(xhr, status, error) {
            mostrarMensaje("#mensaje", "Error: " + error, "danger");
        }
    });
});

$("#btton").click(function() {
    var cod = $("#pk_e").val();
    
    $.ajax({
        type: "POST",
        url: "controlador/tipos_vehiculo.jsp",
        data: {tipo: 'eliminar', pk: cod},
        dataType: "text",
        success: function(response) {
            mostrarMensaje("#mensajeEli", response, "success");
            setTimeout(function() {
                cargarDatos();  // Recargar tabla
                $('#exampleModalE').modal('hide');
                $("#mensajeEli").html('');
            }, 1000);
        },
        error: function(xhr, status, error) {
            mostrarMensaje("#mensajeEli", "Error: " + error, "danger");
        }
    });
});

function rellenar(cod, nombre, descripcion) {
    $("#pk").val(cod);
    $("#nombre_tipo").val(nombre);
    $("#descripcion").val(descripcion || '');
}

function bntdelete(cod_tipo) {
    $("#pk_e").val(cod_tipo);
}

function mostrarMensaje(elemento, mensaje, tipo) {
    var icono = tipo === 'success' ? 'check-circle' : 'exclamation-triangle';
    var html = '<div class="alert alert-' + tipo + ' alert-dismissible fade show" role="alert">' +
               '<i class="fas fa-' + icono + '"></i> ' + mensaje +
               '<button type="button" class="close" data-dismiss="alert">' +
               '<span>&times;</span></button></div>';
    $(elemento).html(html);
    
    setTimeout(function() {
        $(elemento).html('');
    }, 3000);
}

$('#exampleModal').on('hidden.bs.modal', function() {
    $("#form")[0].reset();
    $("#mensaje").html('');
});
</script>

<%@include file="footer.jsp"%>