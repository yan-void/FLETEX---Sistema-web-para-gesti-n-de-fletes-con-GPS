<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>FLETEX | Iniciar sesión</title>
  <link rel="stylesheet" href="vendor/fonts/fletex-fonts.css">
  <link rel="stylesheet" href="plugins/fontawesome-free/css/all.min.css">
  <link rel="stylesheet" href="plugins/icheck-bootstrap/icheck-bootstrap.min.css">
  <link rel="stylesheet" href="dist/css/adminlte.min.css">
  <link rel="stylesheet" href="css/fletex-alerts.css?v=47">
  <script src="plugins/jquery/jquery.min.js"></script>
  <style>
    :root{--amber:#f59e0b;--amber-dark:#d97706;--ink:#20252b;--muted:#68707a;--surface:#f4f5f6;}
    *{box-sizing:border-box}
    body.auth-page{min-height:100vh;margin:0;background:linear-gradient(135deg,#f7f7f6 0%,#eceeed 100%);font-family:'Source Sans Pro',sans-serif;color:var(--ink);}
    .auth-shell{min-height:100vh;display:grid;grid-template-columns:minmax(330px,1.05fr) minmax(420px,.95fr);}
    .auth-hero{position:relative;overflow:hidden;padding:64px clamp(38px,6vw,88px);display:flex;flex-direction:column;justify-content:center;background:linear-gradient(145deg,#20252b 0%,#30363d 100%);color:#fff;}
    .auth-hero:before,.auth-hero:after{content:"";position:absolute;border-radius:50%;background:rgba(245,158,11,.12)}
    .auth-hero:before{width:360px;height:360px;right:-130px;top:-120px}.auth-hero:after{width:260px;height:260px;left:-100px;bottom:-100px}
    .brand{position:relative;z-index:1;display:flex;align-items:center;gap:14px;margin-bottom:42px}.brand-mark{width:52px;height:52px;border-radius:16px;background:var(--amber);display:grid;place-items:center;color:#20252b;font-size:25px;box-shadow:0 14px 30px rgba(245,158,11,.25)}
    .brand-name{font-size:30px;font-weight:700;letter-spacing:1px;margin:0}.brand-sub{color:#bcc2c8;font-size:14px;margin-top:2px}
    .hero-content{position:relative;z-index:1;max-width:620px}.hero-content h1{font-size:clamp(36px,4.6vw,62px);line-height:1.04;font-weight:700;margin:0 0 22px}.hero-content h1 span{color:var(--amber)}
    .hero-content p{font-size:19px;line-height:1.55;color:#d5d9dd;max-width:560px;margin-bottom:34px}
    .benefits{display:grid;gap:16px}.benefit{display:flex;align-items:center;gap:13px;color:#edf0f2}.benefit i{width:34px;height:34px;border-radius:11px;display:grid;place-items:center;background:rgba(245,158,11,.16);color:var(--amber)}
    .auth-panel{padding:38px clamp(24px,5vw,72px);display:flex;align-items:center;justify-content:center;}
    .login-card-modern{width:100%;max-width:500px;background:#fff;border-radius:26px;padding:42px;box-shadow:0 25px 70px rgba(25,31,36,.12);border:1px solid rgba(30,35,40,.06)}
    .welcome-badge{display:inline-flex;align-items:center;gap:8px;background:#fff6e5;color:#9a5a00;padding:7px 12px;border-radius:999px;font-weight:600;font-size:13px;margin-bottom:16px}.login-card-modern h2{font-size:34px;font-weight:700;margin:0 0 8px}.subtitle{color:var(--muted);margin-bottom:30px;font-size:16px}
    .field-label{font-weight:600;margin-bottom:8px;display:block}.input-wrap{position:relative;margin-bottom:20px}.input-wrap i{position:absolute;left:17px;top:50%;transform:translateY(-50%);color:#9aa1a8}.input-modern{height:52px;border:1px solid #dfe3e6;border-radius:14px;padding:0 48px 0 46px;width:100%;outline:none;transition:.2s;background:#fbfbfb}.input-modern:focus{border-color:var(--amber);background:#fff;box-shadow:0 0 0 4px rgba(245,158,11,.10)}
    .pass-toggle{position:absolute;right:12px;top:50%;transform:translateY(-50%);border:0;background:transparent;color:#7d858d;padding:8px;cursor:pointer}.pass-toggle i{position:static;transform:none}
    .btn-login{width:100%;height:54px;border:0;border-radius:14px;background:linear-gradient(135deg,var(--amber),var(--amber-dark));font-weight:700;color:#20252b;font-size:16px;box-shadow:0 12px 24px rgba(245,158,11,.22);transition:.2s}.btn-login:hover{transform:translateY(-1px);box-shadow:0 16px 30px rgba(245,158,11,.3)}.btn-login:disabled{opacity:.7;cursor:wait}
    .register-box{margin-top:24px;padding-top:22px;border-top:1px solid #eceff1;text-align:center;color:var(--muted)}.register-link{display:inline-flex;align-items:center;gap:7px;margin-top:10px;font-weight:700;color:#b56500;text-decoration:none}.register-link:hover{color:#874b00;text-decoration:none}
    #mensaje{margin-top:18px}.alert{border-radius:12px}.small-note{text-align:center;color:#92999f;font-size:12px;margin-top:18px}
    @media(max-width:900px){.auth-shell{grid-template-columns:1fr}.auth-hero{display:none}.auth-panel{min-height:100vh;padding:24px}.login-card-modern{padding:32px 25px;border-radius:22px}}
  </style>
</head>
<body class="auth-page">
<div class="auth-shell">
  <section class="auth-hero">
    <div class="brand">
      <div class="brand-mark"><i class="fas fa-truck"></i></div>
      <div><div class="brand-name">FLETEX</div><div class="brand-sub">Gestión inteligente de fletes</div></div>
    </div>
    <div class="hero-content">
      <h1>Tu envío, <span>más simple</span> desde el primer kilómetro.</h1>
      <p>Solicita un flete, sigue el recorrido y administra tus servicios desde una sola plataforma.</p>
      <div class="benefits">
        <div class="benefit"><i class="fas fa-map-marked-alt"></i><span>Seguimiento del envío y ubicación del chofer</span></div>
        <div class="benefit"><i class="fas fa-calculator"></i><span>Estimación automática del precio del servicio</span></div>
        <div class="benefit"><i class="fas fa-file-invoice"></i><span>Factura disponible al finalizar el servicio</span></div>
      </div>
    </div>
  </section>

  <main class="auth-panel">
    <div class="login-card-modern">
      <div class="welcome-badge"><i class="fas fa-route"></i> Bienvenido a Fletex</div>
      <h2>Iniciar sesión</h2>
      <div class="subtitle">Ingresa tus datos para continuar.</div>
      <form id="form" autocomplete="on">
        <input type="hidden" id="tipo" name="tipo" value="login">
        <label class="field-label" for="usuario">Usuario o correo electrónico</label>
        <div class="input-wrap">
          <i class="fas fa-user"></i>
          <input type="text" class="input-modern" placeholder="Ej.: Juan o juan@correo.com" id="usuario" name="usuario" autocomplete="username" required>
        </div>
        <label class="field-label" for="pass">Contraseña</label>
        <div class="input-wrap">
          <i class="fas fa-lock"></i>
          <input type="password" class="input-modern" placeholder="Tu contraseña" id="pass" name="pass" autocomplete="current-password" required>
          <button type="button" class="pass-toggle" id="togglePass" aria-label="Mostrar contraseña"><i class="fas fa-eye"></i></button>
        </div>
        <button type="submit" class="btn-login" id="bton"><i class="fas fa-sign-in-alt mr-2"></i>Ingresar</button>
        <div id="mensaje"></div>
      </form>
      <div class="register-box">
        <div>¿Todavía no tienes una cuenta?</div>
        <a href="registrarse.jsp" class="register-link"><i class="fas fa-user-plus"></i> Crear cuenta como cliente</a>
      </div>
      <div class="small-note"><i class="fas fa-shield-alt mr-1"></i> Acceso exclusivo para usuarios registrados.</div>
    </div>
  </main>
</div>
<script>
(function(){
  function login(){
    var usuario=$.trim($('#usuario').val()), pass=$('#pass').val();
    if(!usuario || !pass){ $('#mensaje').html("<div class='alert alert-warning'>Completa usuario y contraseña.</div>"); return; }
    $('#bton').prop('disabled',true).html("<i class='fas fa-spinner fa-spin mr-2'></i>Ingresando...");
    $.ajax({type:'POST',url:'controlador/login.jsp',data:$('#form').serialize(),success:function(response){
      if($.trim(response)==='1'){ window.location.href='dashboard.jsp'; }
      else { $('#mensaje').html(response); $('#bton').prop('disabled',false).html("<i class='fas fa-sign-in-alt mr-2'></i>Ingresar"); }
    },error:function(){ $('#mensaje').html("<div class='alert alert-danger'>No se pudo conectar con el servidor.</div>"); $('#bton').prop('disabled',false).html("<i class='fas fa-sign-in-alt mr-2'></i>Ingresar"); }});
  }
  $('#form').on('submit',function(e){e.preventDefault();login();});
  $('#togglePass').on('click',function(){var p=$('#pass');var show=p.attr('type')==='password';p.attr('type',show?'text':'password');$(this).find('i').toggleClass('fa-eye fa-eye-slash');});
  var params=new URLSearchParams(window.location.search); if(params.get('registro')==='ok') $('#mensaje').html("<div class='alert alert-success'><i class='fas fa-check-circle mr-1'></i> Cuenta creada correctamente. Ya puedes iniciar sesión.</div>");
})();
</script>
</body>
</html>
