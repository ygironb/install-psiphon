# Psiphon VPN

Es una herramienta gratuita y de código abierto diseñada para eludir bloqueos y censura en internet mediante una combinación de tecnologías de VPN, proxy y túneles cifrados.


## ✨ Características Principales

• Combinación de protocolos: Enruta el tráfico a través de una red global de servidores usando VPN, SSH y proxies web.
• Ofuscación del tráfico: Disfraza la conexión para que parezca tráfico normal y cambie de ruta o protocolo si un método queda bloqueado.
• Uso sin registro: Permite conectarse sin crear una cuenta ni ingresar correo electrónico.

Alcance y limitaciones

• Acceso y bloqueos: Ayuda a sortear restricciones geográficas o de red, aunque su velocidad y estabilidad dependen de la red local y del servidor elegido.
• Privacidad: Cifra el tráfico hacia el servidor y oculta los sitios visitados frente al proveedor de red, pero no reemplaza buenas prácticas de seguridad ni garantiza anonimato absoluto.
• Versiones: Cuenta con versiones gratuitas y opciones de pago o mejoras de velocidad según la plataforma (como Android, iOS y Windows).


## 🛠️ Como instalar Psiphon VPN

> [!IMPORTANT]
> Si su servidor está detrás de un proxy corporativo, para descargar el script tiene que exportar las variables para que pueda salir a internet. Si lo usas con autenticación utilice el siguiente formato reajustando los datos de su infraestructura:
http://user:password@proxy.enterprise.cu:3128

#### 👉 **Si lo anterior no es su escenario, vaya directo al punto 1️⃣**

### ✒️ Exportar las variables:
``` sh
export http_proxy="http://proxy.cualquiera.cu:3128/"
export https_proxy="http://proxy.cualquiera.cu:3128/"
```
### ✒️ También tienes que correr los comandos siguientes para que "git" funcione correctamente:

``` sh
echo "[http]" >> ~/.gitconfig
echo "    proxy = http://proxy.cualquiera.cu:3128/" >> ~/.gitconfig
```

### 1️⃣.  Clone el repositorio para descargar el script en su servidor. Copie y pegue en su terminal

``` sh
   git clone https://github.com/ygironb/install-psiphon.git
```
### 2️⃣.  Permisos de ejecución
``` sh
  sudo chmod +x install-psiphon.sh
```
### 3️⃣.  Ejecutarlo  

``` sh
 sudo ./install-psiphon.sh
```


### > Para cuál servicio quieres instalar Psiphon
![InstalaciónTerminada](./capturas/01-images.jpg)

### > Una vez completada la instalación le mostrará la salida siguiente
![AbriendoConsola Web](./capturas/02-image.jpg)

### > Puertos escuchando
![DirectorioActivo](./capturas/03-image.jpg)

<p align="center">
  Contántame por Telegram: https://t.me/ygironb81
</p>
