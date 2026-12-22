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
                        <i class="fas fa-cubes"></i> Tipos de Carga
                    </h1>
                </div>
                <div class="col-12 col-sm-6">
                    <ol class="breadcrumb float-sm-right">
                        <li class="breadcrumb-item"><a href="dashboard.jsp"><i class="fas fa-home"></i> Inicio</a></li>
                        <li class="breadcrumb-item active">Tipos de Carga</li>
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
                                <button type="button" class="btn btn-primary" data-toggle="modal" data-target="#exampleModal" onclick="titulo('Nuevo Tipo de Carga', 'cargar', 'Guardar')">
                                    <i class="fas fa-plus-circle"></i> Nuevo Tipo de Carga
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
                                            <th>NOMBRE CARGA</th>
                                            <th>DESCRIPCIÓN</th>
                                            <th>TARIFA BASE (Gs.)</th>
                                            <th>TARIFA POR KM (Gs.)</th>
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
                    <i class="fas fa-box"></i> Título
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
                        <label for="nombre_carga">
                            <i class="fas fa-tag"></i> Nombre de la Carga <span class="text-danger">*</span>
                        </label>
                        <input type="text" class="form-control" id="nombre_carga" name="nombre_carga" required 
                               placeholder="Ej: MUEBLES, ELECTRODOMESTICOS, MAQUINARIA, MERCADERIA">
                        <small class="text-muted">Ingrese el nombre del tipo de carga</small>
                    </div>
                    
                    <div class="form-group">
                        <label for="descripcion">
                            <i class="fas fa-align-left"></i> Descripción
                        </label>
                        <textarea class="form-control" id="descripcion" name="descripcion" rows="3" 
                                  placeholder="Ej: MUEBLES: DECORADO DE CASA Y COMODIDAD, MAQUINARIA: MAQUINAS GRANDES PARA AYUDAR EN CONSTRUCCION O MAQUINAS DE GIMNASIO, etc."></textarea>
                        <small class="text-muted">Descripción opcional del tipo de carga</small>
                    </div>
                    <div class="row">
                        <div class="col-md-6">
                            <div class="form-group">
                                <label for="tarifa_base">
                                    <i class="fas fa-hand-holding-usd"></i> Tarifa Base (Gs) <span class="text-danger">*</span>
                                </label>
                                <input type="number" class="form-control" id="tarifa_base" name="tarifa_base"
                                       min="0" step="100" placeholder="Ej: 50000" required>
                                <small class="text-muted">Cargo fijo inicial por tipo de carga</small>
                            </div>
                        </div>
                        <div class="col-md-6">
                            <div class="form-group">
                                <label for="tarifa_por_km">
                                    <i class="fas fa-money-bill-wave"></i> Tarifa por Km (Gs) <span class="text-danger">*</span>
                                </label>
                                <input type="number" class="form-control" id="tarifa_por_km" name="tarifa_por_km"
                                       min="0" step="100" placeholder="Ej: 5000" required>
                                <small class="text-muted">Valor adicional por kilómetro recorrido</small>
                            </div>
                        </div>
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
                <h5>¿Está seguro que desea eliminar este tipo de carga?</h5>
                <p class="text-muted">
                    <i class="fas fa-info-circle"></i> Si hay envíos asociados a este tipo de carga, no se podrá eliminar.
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
    
    .badge-carga {
        background-color: #ffc107;
        color: #333;
        padding: 3px 10px;
        border-radius: 15px;
        font-size: 11px;
        font-weight: 500;
    }
    
    .dataTables_wrapper .table td { vertical-align: middle; }
    #tablaDatos td:nth-child(4), #tablaDatos td:nth-child(5) { white-space: nowrap; font-weight: 600; }
    .descripcion-cell {
        max-width: 350px;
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
            { "data": "tarifa_base" },
            { "data": "tarifa_por_km" },
            { "data": "accion" }
        ],
        "columnDefs": [
            { "width": "7%", "targets": 0 },
            { "width": "20%", "targets": 1 },
            { "width": "31%", "targets": 2 },
            { "width": "14%", "targets": 3 },
            { "width": "14%", "targets": 4 },
            { "width": "14%", "targets": 5 }
        ]
    });
    
    // Cargar datos iniciales
    cargarDatos();
});

function titulo(dato, funcion, boton) {
    $("#exampleModalLabel").html('<i class="fas fa-box"></i> ' + dato);
    $("#tipo").val(funcion);
    $("#bton").html('<i class="fas fa-save"></i> ' + boton);
}

function cargarDatos() {
    $.ajax({
        type: "GET",
        url: "controlador/tipos_carga.jsp",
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
            $("#tbllistado").html('<tr><td colspan="6" class="text-center text-danger">Error al cargar los datos</td></tr>');
        }
    });
}

$(document).on('click', '.btn-editar-carga', function() {
    var b = $(this);
    var nombre = JSON.parse(b.attr('data-nombre'));
    var descripcion = JSON.parse(b.attr('data-descripcion'));
    titulo('Editar Tipo de Carga', 'modificar', 'Modificar');
    rellenar(b.data('id'), nombre, descripcion, b.data('km'), b.data('base'));
});

$("#bton").click(function() {
    if (!$("#nombre_carga").val().trim()) {
        mostrarMensaje("#mensaje", "Ingrese el nombre del tipo de carga", "danger");
        $("#nombre_carga").focus();
        return;
    }
    
    if ($("#nombre_carga").val().trim().length < 3) {
        mostrarMensaje("#mensaje", "El nombre debe tener al menos 3 caracteres", "danger");
        $("#nombre_carga").focus();
        return;
    }
    if ($("#tarifa_base").val() === "" || Number($("#tarifa_base").val()) < 0) {
        mostrarMensaje("#mensaje", "Ingrese una tarifa base válida", "danger");
        $("#tarifa_base").focus();
        return;
    }
    if ($("#tarifa_por_km").val() === "" || Number($("#tarifa_por_km").val()) < 0) {
        mostrarMensaje("#mensaje", "Ingrese una tarifa por km válida", "danger");
        $("#tarifa_por_km").focus();
        return;
    }
    
    $.ajax({
        type: "POST",
        url: "controlador/tipos_carga.jsp",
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
        url: "controlador/tipos_carga.jsp",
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

function rellenar(cod, nombre, descripcion, tarifa_por_km, tarifa_base) {
    $("#pk").val(cod);
    $("#nombre_carga").val(nombre);
    $("#descripcion").val(descripcion || '');
    $("#tarifa_por_km").val(tarifa_por_km || '');
    $("#tarifa_base").val(tarifa_base || '');
}

function bntdelete(cod_tipo_carga) {
    $("#pk_e").val(cod_tipo_carga);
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