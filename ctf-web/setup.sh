#!/bin/bash
# ═══════════════════════════════════════════════════════════════
#  CIBERSEGURIDAD CTF - Script de despliegue del servidor web
#  Ejecutar en la máquina víctima dentro de GNS3
# ═══════════════════════════════════════════════════════════════

set -e

WEBROOT="/var/www/html"
ZIP_NAME="secret_data.zip"
SERVER_IP="192.168.1.50"   # <-- Ajusta esta IP a la de tu VM en GNS3

echo ""
echo "  ╔══════════════════════════════════════════════════╗"
echo "  ║     CIBERSEGURIDAD CTF - Setup del Servidor     ║"
echo "  ╚══════════════════════════════════════════════════╝"
echo ""

# ─── 1. Verificar que se ejecuta como root ───────────────────
if [ "$EUID" -ne 0 ]; then
  echo "  [!] Ejecuta este script como root: sudo ./setup.sh"
  exit 1
fi

# ─── 2. Instalar dependencias ────────────────────────────────
echo "  [*] Instalando dependencias..."
apt-get update -qq
apt-get install -y -qq apache2 python3 zip curl > /dev/null 2>&1
echo "  [✓] Apache y dependencias instalados"

# ─── 3. Crear estructura de directorios ─────────────────────
echo "  [*] Creando estructura de directorios..."
mkdir -p "$WEBROOT/files"
echo "  [✓] Directorios creados"

# ─── 4. Copiar archivos web ──────────────────────────────────
echo "  [*] Copiando archivos web..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

cp "$SCRIPT_DIR/index.html"       "$WEBROOT/index.html"
cp "$SCRIPT_DIR/files/index.html" "$WEBROOT/files/index.html"

# Coloca aquí tu archivo ZIP (ya elaborado por ti)
if [ -f "$SCRIPT_DIR/$ZIP_NAME" ]; then
  cp "$SCRIPT_DIR/$ZIP_NAME" "$WEBROOT/files/$ZIP_NAME"
  echo "  [✓] ZIP copiado correctamente"
else
  echo "  [!] AVISO: No se encontró '$ZIP_NAME' en el directorio del script."
  echo "      Coloca tu archivo ZIP en: $SCRIPT_DIR/$ZIP_NAME"
  echo "      Luego cópialo manualmente a: $WEBROOT/files/$ZIP_NAME"
fi

# ─── 5. Configurar Apache ─────────────────────────────────────
echo "  [*] Configurando Apache..."

# Deshabilitar la página por defecto de Apache
a2dissite 000-default.conf > /dev/null 2>&1 || true

# Crear VirtualHost para el CTF
cat > /etc/apache2/sites-available/ctf.conf << 'EOF'
<VirtualHost *:80>
    ServerAdmin webmaster@localhost
    DocumentRoot /var/www/html

    # Habilitar listado SOLO en /files (para CTF)
    <Directory /var/www/html>
        Options -Indexes
        AllowOverride None
        Require all granted
    </Directory>

    <Directory /var/www/html/files>
        Options +Indexes
        AllowOverride None
        Require all granted
        # Header para simular un servidor "descuidado"
        Header set Server "Apache/2.4.57 (Debian)"
    </Directory>

    ErrorLog ${APACHE_LOG_DIR}/ctf_error.log
    CustomLog ${APACHE_LOG_DIR}/ctf_access.log combined
</VirtualHost>
EOF

# Habilitar módulos necesarios
a2enmod headers > /dev/null 2>&1
a2ensite ctf.conf > /dev/null 2>&1
echo "  [✓] Apache configurado"

# ─── 6. Ajustar permisos ─────────────────────────────────────
echo "  [*] Ajustando permisos..."
chown -R www-data:www-data "$WEBROOT"
chmod -R 755 "$WEBROOT"
chmod 644 "$WEBROOT/index.html"
chmod 644 "$WEBROOT/files/index.html"
[ -f "$WEBROOT/files/$ZIP_NAME" ] && chmod 644 "$WEBROOT/files/$ZIP_NAME"
echo "  [✓] Permisos establecidos"

# ─── 7. Iniciar / reiniciar Apache ───────────────────────────
echo "  [*] Iniciando servidor Apache..."
systemctl enable apache2 > /dev/null 2>&1
systemctl restart apache2
echo "  [✓] Apache corriendo en puerto 80"

# ─── 8. Verificación final ────────────────────────────────────
echo ""
echo "  ─────────────────────────────────────────────────────"
echo "  [✓] DESPLIEGUE COMPLETADO"
echo ""
echo "  URL Landing:  http://$SERVER_IP/"
echo "  URL Oculta:   http://$SERVER_IP/files/"   
echo "  ZIP:          http://$SERVER_IP/files/$ZIP_NAME"
echo ""
echo "  Verifica con:"
echo "    curl -I http://$SERVER_IP/"
echo "    curl -I http://$SERVER_IP/files/"
echo "  ─────────────────────────────────────────────────────"
echo ""
