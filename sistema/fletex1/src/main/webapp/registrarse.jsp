<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
  <title>FLETEX | Crear cuenta</title>
  <link rel="stylesheet" href="vendor/fonts/fletex-fonts.css">
  <link rel="stylesheet" href="plugins/fontawesome-free/css/all.min.css"><link rel="stylesheet" href="dist/css/adminlte.min.css">
  <link rel="stylesheet" href="css/fletex-alerts.css?v=47">
  <script src="plugins/jquery/jquery.min.js"></script>
  <style>
    :root{--amber:#f59e0b;--amber-dark:#d97706;--ink:#20252b;--muted:#68707a}
    *{box-sizing:border-box}body{margin:0;min-height:100vh;background:linear-gradient(135deg,#f5f6f5,#e9eceb);font-family:'Source Sans Pro',sans-serif;color:var(--ink)}
    .register-shell{min-height:100vh;display:grid;grid-template-columns:.78fr 1.22fr}.side{background:linear-gradient(155deg,#20252b,#343b42);padding:56px clamp(32px,5vw,70px);color:#fff;display:flex;flex-direction:column;justify-content:center;position:relative;overflow:hidden}.side:after{content:"";position:absolute;width:330px;height:330px;border-radius:50%;background:rgba(245,158,11,.12);right:-130px;bottom:-120px}.brand{display:flex;align-items:center;gap:13px;margin-bottom:42px;position:relative;z-index:1}.brand-icon{width:50px;height:50px;border-radius:15px;background:var(--amber);color:#222;display:grid;place-items:center;font-size:24px}.brand strong{font-size:28px;letter-spacing:1px}.side h1{font-size:45px;line-height:1.08;font-weight:700;max-width:480px;position:relative;z-index:1}.side h1 span{color:var(--amber)}.side p{font-size:18px;color:#cfd4d8;line-height:1.55;max-width:470px;position:relative;z-index:1}.mini-list{display:grid;gap:13px;margin-top:25px;position:relative;z-index:1}.mini-list div{display:flex;gap:11px;align-items:center}.mini-list i{color:var(--amber)}
    .panel{padding:38px clamp(22px,5vw,70px);display:flex;justify-content:center;align-items:center}.card-reg{width:100%;max-width:720px;background:#fff;border-radius:26px;padding:38px 42px;box-shadow:0 24px 70px rgba(30,36,42,.12)}.back{display:inline-flex;align-items:center;gap:7px;color:#6b7278;text-decoration:none;margin-bottom:19px;font-weight:600}.back:hover{color:#9a5a00;text-decoration:none}.badge-reg{display:inline-flex;gap:8px;align-items:center;background:#fff4df;color:#9b5c00;border-radius:999px;padding:7px 12px;font-size:13px;font-weight:700}.card-reg h2{font-size:33px;font-weight:700;margin:12px 0 5px}.subtitle{color:var(--muted);margin-bottom:26px}.grid{display:grid;grid-template-columns:1fr 1fr;gap:18px}.field.full{grid-column:1/-1}.field label{display:block;font-weight:600;margin-bottom:7px}.input-wrap{position:relative}.input-wrap>i{position:absolute;left:15px;top:50%;transform:translateY(-50%);color:#9aa1a8}.control{width:100%;height:50px;border:1px solid #dfe3e6;border-radius:13px;background:#fbfbfb;padding:0 42px;outline:none;transition:.2s}.control:focus{border-color:var(--amber);background:#fff;box-shadow:0 0 0 4px rgba(245,158,11,.1)}.toggle{position:absolute;right:7px;top:50%;transform:translateY(-50%);border:0;background:none;color:#858c93;padding:8px}.toggle i{position:static;transform:none}.hint{font-size:12px;color:#8b9298;margin-top:5px}.terms{margin:22px 0;color:#646c73;font-size:14px}.btn-create{height:53px;width:100%;border:0;border-radius:14px;background:linear-gradient(135deg,var(--amber),var(--amber-dark));font-weight:700;color:#20252b;font-size:16px;box-shadow:0 12px 24px rgba(245,158,11,.2)}.btn-create:disabled{opacity:.7}.signin{text-align:center;margin-top:20px;color:#737b82}.signin a{font-weight:700;color:#aa6200}.alert{border-radius:12px;margin-top:17px}
    @media(max-width:900px){.register-shell{grid-template-columns:1fr}.side{display:none}.panel{min-height:100vh;padding:22px}.card-reg{padding:30px 24px}.grid{grid-template-columns:1fr}.field.full{grid-column:auto}}
  </style>
</head>
<body>
<div class="register-shell">
  <aside class="side">
    <div class="brand"><div class="brand-icon"><i class="fas fa-truck"></i></div><strong>FLETEX</strong></div>
    <h1>Crea tu cuenta y comienza a <span>mover tus envíos.</span></h1>
    <p>Regístrate inicialmente como cliente. Más adelante, si lo deseas, podrás completar tus datos y convertirte también en chofer.</p>
    <div class="mini-list"><div><i class="fas fa-check-circle"></i> Solicita servicios de flete</div><div><i class="fas fa-check-circle"></i> Sigue tus envíos</div><div><i class="fas fa-check-circle"></i> Consulta tus comprobantes</div></div>
  </aside>
  <main class="panel">
    <div class="card-reg">
      <a class="back" href="index.jsp"><i class="fas fa-arrow-left"></i> Volver al inicio de sesión</a><br>
      <div class="badge-reg"><i class="fas fa-user-plus"></i> Registro de cliente</div>
      <h2>Crear una cuenta</h2><div class="subtitle">Completa tus datos personales y fiscales para comenzar a utilizar Fletex.</div>
      <form id="form" autocomplete="on">
        <input type="hidden" name="tipo" value="crear">
        <div class="grid">
          <div class="field"><label for="nombre">Nombre</label><div class="input-wrap"><i class="fas fa-user"></i><input class="control" id="nombre" name="nombre" type="text" placeholder="Tu nombre" required maxlength="80"></div></div>
          <div class="field"><label for="apellido">Apellido</label><div class="input-wrap"><i class="fas fa-user"></i><input class="control" id="apellido" name="apellido" type="text" placeholder="Tu apellido" required maxlength="80"></div></div>
          <div class="field full"><label for="documento">Documento</label><div class="input-wrap"><i class="fas fa-id-card"></i><input class="control" id="documento" name="documento" type="text" placeholder="RUC o cédula de identidad" required maxlength="30"></div><div class="hint">Ingresa tu RUC. Si no dispones de RUC, ingresa tu cédula de identidad.</div></div>
          <div class="field full"><label for="email">Correo electrónico</label><div class="input-wrap"><i class="fas fa-envelope"></i><input class="control" id="email" name="email" type="email" placeholder="nombre@correo.com" autocomplete="email" required maxlength="120"></div></div>
          <div class="field full"><label for="telefono">Número de teléfono</label><div class="input-wrap"><i class="fas fa-phone"></i><input class="control" id="telefono" name="telefono" type="text" placeholder="Ej.: 0981123456" autocomplete="tel" required maxlength="30"></div><div class="hint">Utilizaremos este dato para identificar y contactar al cliente durante el servicio.</div></div>
          <div class="field"><label for="pass">Contraseña</label><div class="input-wrap"><i class="fas fa-lock"></i><input class="control" id="pass" name="pass" type="password" placeholder="Contraseña" autocomplete="new-password" required><button class="toggle" type="button" data-target="pass"><i class="fas fa-eye"></i></button></div></div>
          <div class="field"><label for="pass_rep">Repetir contraseña</label><div class="input-wrap"><i class="fas fa-lock"></i><input class="control" id="pass_rep" name="pass_rep" type="password" placeholder="Repite la contraseña" autocomplete="new-password" required><button class="toggle" type="button" data-target="pass_rep"><i class="fas fa-eye"></i></button></div></div>
        </div>
        <div class="terms"><i class="fas fa-info-circle mr-1"></i> La cuenta se creará como <strong>cliente</strong>. Este documento se utilizará para identificarte y para la facturación de los servicios. Ingresa tu RUC o, si no dispones de uno, tu cédula de identidad.</div>
        <button type="submit" class="btn-create" id="bton"><i class="fas fa-user-check mr-2"></i>Crear mi cuenta</button>
        <div id="mensaje"></div>
      </form>
      <div class="signin">¿Ya tienes una cuenta? <a href="index.jsp">Iniciar sesión</a></div>
    </div>
  </main>
</div>
<script>
(function(){
  $('.toggle').on('click',function(){var id=$(this).data('target'),p=$('#'+id),show=p.attr('type')==='password';p.attr('type',show?'text':'password');$(this).find('i').toggleClass('fa-eye fa-eye-slash');});
  $('#form').on('submit',function(e){e.preventDefault();var p=$('#pass').val(),r=$('#pass_rep').val();if(p!==r){$('#mensaje').html("<div class='alert alert-warning'>Las contraseñas no coinciden.</div>");return;}if(p.length<3){$('#mensaje').html("<div class='alert alert-warning'>La contraseña debe tener al menos 3 caracteres.</div>");return;}
    $('#bton').prop('disabled',true).html("<i class='fas fa-spinner fa-spin mr-2'></i>Creando cuenta...");
    $.ajax({type:'POST',url:'controlador/registrarse.jsp',data:$('#form').serialize(),success:function(resp){var t=$.trim(resp);if(t==='1'){window.location.href='index.jsp?registro=ok';}else{$('#mensaje').html(resp);$('#bton').prop('disabled',false).html("<i class='fas fa-user-check mr-2'></i>Crear mi cuenta");}},error:function(){$('#mensaje').html("<div class='alert alert-danger'>No se pudo completar el registro.</div>");$('#bton').prop('disabled',false).html("<i class='fas fa-user-check mr-2'></i>Crear mi cuenta");}});
  });
})();
</script>
</body>
</html>
