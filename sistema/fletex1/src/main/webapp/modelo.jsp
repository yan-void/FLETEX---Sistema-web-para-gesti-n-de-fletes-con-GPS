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
                        <i class="fas fa-car-side"></i> Modelos de Vehículos
                    </h1>
                </div>
                <div class="col-12 col-sm-6">
                    <ol class="breadcrumb float-sm-right">
                        <li class="breadcrumb-item"><a href="dashboard.jsp"><i class="fas fa-home"></i> Inicio</a></li>
                        <li class="breadcrumb-item active">Modelos</li>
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
                                <button type="button" class="btn btn-primary" data-toggle="modal" data-target="#exampleModal" onclick="cargarMarcas(); titulo('Nuevo Modelo', 'cargar', 'Guardar')">
                                    <i class="fas fa-plus-circle"></i> Nuevo Modelo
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
                                            <th>MARCA</th>
                                            <th>MODELO</th>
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
                    <i class="fas fa-car"></i> Título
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
                        <label for="id_marca">
                            <i class="fas fa-trademark"></i> Marca <span class="text-danger">*</span>
                        </label>
                        <select class="form-control" id="id_marca" name="id_marca" required>
                            <option value="">Seleccione una marca</option>
                        </select>
                        <small class="text-muted">Seleccione la marca del vehículo</small>
                    </div>
                    
                    <div class="form-group">
                        <label for="nombre_modelo">
                            <i class="fas fa-car-side"></i> Nombre del Modelo <span class="text-danger">*</span>
                        </label>
                        <input type="text" class="form-control" id="nombre_modelo" name="nombre_modelo" required 
                               placeholder="Ej: Corolla, Civic, Focus, 208">
                        <small class="text-muted">Ingrese el nombre del modelo de vehículo</small>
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
                <h5>¿Está seguro que desea eliminar este modelo?</h5>
                <p class="text-muted">
                    <i class="fas fa-info-circle"></i> Si hay vehículos asociados a este modelo, no se podrá eliminar.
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
    }
    
    .badge-modelo {
        background-color: #6c757d;
        color: white;
        padding: 3px 10px;
        border-radius: 15px;
        font-size: 11px;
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
            { "data": "marca" },
            { "data": "modelo" },
            { "data": "accion" }
        ]
    });
    
    // Cargar datos iniciales
    cargarDatos();
});

function titulo(dato, funcion, boton) {
    $("#exampleModalLabel").html('<i class="fas fa-car"></i> ' + dato);
    $("#tipo").val(funcion);
    $("#bton").html('<i class="fas fa-save"></i> ' + boton);
}

function cargarDatos() {
    $.ajax({
        type: "GET",
        url: "controlador/modelo.jsp",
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

function cargarMarcas() {
    $.ajax({
        type: "GET",
        url: "controlador/modelo.jsp",
        data: {tipo: 'listar_marcas'},
        dataType: "json",
        success: function(response) {
            var options = '<option value="">Seleccione una marca</option>';
            for (var i = 0; i < response.length; i++) {
                options += '<option value="' + response[i].id + '">' + response[i].nombre + '</option>';
            }
            $("#id_marca").html(options);
        },
        error: function() {
            $("#id_marca").html('<option value="">Error al cargar marcas</option>');
        }
    });
}

$("#bton").click(function() {
    if (!$("#id_marca").val()) {
        mostrarMensaje("#mensaje", "Seleccione una marca", "danger");
        $("#id_marca").focus();
        return;
    }
    if (!$("#nombre_modelo").val().trim()) {
        mostrarMensaje("#mensaje", "Ingrese el nombre del modelo", "danger");
        $("#nombre_modelo").focus();
        return;
    }
    if ($("#nombre_modelo").val().trim().length < 2) {
        mostrarMensaje("#mensaje", "El nombre debe tener al menos 2 caracteres", "danger");
        $("#nombre_modelo").focus();
        return;
    }
    
    $.ajax({
        type: "POST",
        url: "controlador/modelo.jsp",
        data: $("#form").serialize(),
        dataType: "text",
        success: function(response) {
            mostrarMensaje("#mensaje", response, "success");
            setTimeout(function() {
                cargarDatos();  // Recargar tabla
                $('#exampleModal').modal('hide');
                $("#mensaje").html('');
                $("#form")[0].reset();
                $("#id_marca").prop('disabled', false);
                $("#id_marca").html('<option value="">Seleccione una marca</option>');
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
        url: "controlador/modelo.jsp",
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

function rellenar(cod, id_marca, nombre_modelo, nombre_marca) {
    $("#pk").val(cod);
    $("#nombre_modelo").val(nombre_modelo);
    $("#id_marca").html('<option value="' + id_marca + '" selected>' + nombre_marca + '</option>');
    $("#id_marca").prop('disabled', true);
}

function bntdelete(cod_modelo) {
    $("#pk_e").val(cod_modelo);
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
    $("#id_marca").prop('disabled', false);
    $("#id_marca").html('<option value="">Seleccione una marca</option>');
    $("#form")[0].reset();
    $("#mensaje").html('');
});
</script>

<%@include file="footer.jsp"%>