# Apoyo para el apartado de autenticación de la tesis

## Contexto persistente para próximas revisiones

- Fecha de verificación: 15 de diciembre de 2026.
- Aplicación móvil Flutter: `G:/PROYECTOS_PROGRAMACION/app_lecturador/app_lecturador`.
- Backend Laravel: `C:/xampp/htdocs/sis_gestion`.
- Documento abierto observado por el agente principal: `borrador_tesis_2026_alvaro_VERSION 0.docx`, página 115. No se ha leído toda la tesis ni se dispone de la ruta completa verificada del documento.
- La página revisada describe autenticación web y móvil, roles y permisos y trazabilidad de operaciones.
- La anotación «Figura X. Código fuente de autenticación. Incorporar el fragmento...» es una indicación provisional que debe sustituirse por la figura y su descripción final.
- La consulta pública de recibos es independiente del login administrativo. No debe afirmarse que toda la aplicación exige autenticación.
- El acceso móvil del personal usa `POST /api/api_login`; recibe un token y lo envía como `Authorization: Bearer ...` para las operaciones protegidas.
- No se ha confirmado el reparto efectivo de permisos de cada cuenta. Distinguir los cargos de la junta directiva de los roles de software. No afirmar que el cargo de secretario implica automáticamente permiso para registrar lecturas.
- Este archivo conserva contexto y material de apoyo; no constituye una revisión completa de la tesis ni acredita pruebas de seguridad.

## Texto listo para copiar al cuerpo de la tesis

En la aplicación móvil, el personal autorizado inicia sesión mediante el envío de su correo electrónico y contraseña a la API del servidor. El método `api_login` valida los datos recibidos, localiza al usuario y comprueba la contraseña mediante `Hash::check`. Cuando las credenciales son correctas, genera un token de autenticación mediante Laravel Sanctum y lo devuelve a la aplicación móvil. Este token se incorpora en el encabezado `Authorization` con el esquema `Bearer` para acceder a los servicios protegidos por el middleware `auth:sanctum`. La consulta pública de recibos se mantiene disponible sin iniciar sesión.

La Figura [número correspondiente] presenta la validación de las credenciales y la generación del token de autenticación empleado por la aplicación móvil para acceder a los servicios protegidos del servidor.

## Título y nota de la figura listos para copiar

**Figura [número correspondiente]**

*Validación de credenciales y generación del token de autenticación móvil*

[Insertar aquí la captura legible del método mostrado a continuación.]

*Nota. Fragmento del método `api_login` del backend Laravel. Elaboración propia.*

Sustituir `[número correspondiente]` por la numeración real y consecutiva de figuras de la tesis. La posición y el estilo definitivos deben seguir el formato exigido por la universidad.

## Método completo para la captura o para copiar

El siguiente bloque reproduce el método completo del archivo verificado; no omite líneas dentro del método. Es una evidencia de la autenticación móvil. La autenticación web utiliza otro controlador y debe explicarse o ilustrarse de forma independiente si se requiere demostrarla.

```php
    public function api_login(Request $request)
    {
        $validated = $request->validate([
            'email' => 'required|string|email',
            'password' => 'required|string',
        ]);

        $user = User::where('email', $validated['email'])->first();

        if (! $user || ! Hash::check($validated['password'], $user->password)) {
            return response()->json([
                'success' => false,
                'status' => 0,
                'msg' => 'Credenciales incorrectas',
            ], 401);
        }

        $token = $user->createToken('flutter-mobile')->plainTextToken;

        return response()->json([
            'success' => true,
            'status' => 1,
            'msg' => 'Inicio de sesion exitoso',
            'data' => [
                'token' => $token,
                'token_type' => 'Bearer',
                'user' => $user->only(['id', 'name', 'email']),
            ],
        ]);
    }
```

## Alternativa de captura más breve

Si el método completo queda demasiado pequeño en la página, capturar únicamente desde la declaración de `api_login` hasta la creación de `$token`. Esa selección es un extracto continuo del método: omite la respuesta JSON de éxito y el cierre del método. En tal caso, usar el título «Comprobación de credenciales y creación del token de autenticación móvil» y explicar la devolución del token en el párrafo, sin presentar el extracto como un método completo.

No sustituir el código por una versión simplificada sin identificarla: la figura debe reflejar la implementación real.

## Cómo incorporarlo en Word

1. Abrir `C:/xampp/htdocs/sis_gestion/app/Http/Controllers/Auth/AuthController.php` en el editor y ubicar `api_login`, que empieza en la línea 34.
2. Aumentar el tamaño de letra del editor y capturar únicamente el método completo, sin paneles que reduzcan su legibilidad. Si no cabe, usar el extracto continuo descrito arriba o trasladar el método completo a un anexo.
3. Sustituir en Word las instrucciones provisionales por el párrafo, el número y título de figura, la imagen y la nota. La etiqueta `[Insertar aquí...]` es solo una guía de este archivo y no debe quedar en la tesis.
4. Revisar al tamaño de impresión que el código sea legible y que imagen, título y nota queden correctamente asociados. Referenciar la figura desde el texto.
5. Para evidenciar el flujo web y móvil completo, complementar con capturas de las interfaces o con otra figura de las rutas protegidas. No usar `api_login` como prueba de ambos mecanismos.

## Evidencias verificadas en el proyecto

- `C:/xampp/htdocs/sis_gestion/app/Http/Controllers/Auth/AuthController.php`, línea 34: método `api_login`; línea 43: comprobación con `Hash::check`; línea 51: `createToken('flutter-mobile')->plainTextToken`; línea 59: tipo de token `Bearer`.
- `C:/xampp/htdocs/sis_gestion/app/Models/User.php`, línea 13: uso de `HasApiTokens` y `HasRoles`.
- `C:/xampp/htdocs/sis_gestion/routes/api.php`, línea 32: ruta `POST /api_login`; línea 41: grupo de operaciones de consumos protegido por `auth:sanctum`; línea 8: consulta pública de conexión.
- `lib/features/auth/data/datasources/auth_remote_datasource.dart`, línea 6: dirección del endpoint; el método `login` envía las credenciales y obtiene `data.token`.
- `lib/features/consumos/data/datasources/consumo_remote_datasource.dart`, línea 147: encabezado `Authorization: Bearer $token`.
- `C:/xampp/htdocs/sis_gestion/routes/web.php`, línea 27: `Auth::routes()` para la autenticación web.
- `C:/xampp/htdocs/sis_gestion/app/Http/Controllers/Auth/LoginController.php`: emplea `AuthenticatesUsers`, redirige a `/admin` y utiliza los middleware `guest` y `auth`.

No se modificaron Word, los controladores ni la lógica de autenticación al preparar este material.
