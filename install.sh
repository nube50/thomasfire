#!/bin/bash
# Instalador de thomasfire - gestor de firewalld con menú y autocompletado

SCRIPT_PATH="/usr/local/bin/thomasfire"
COMPLETION_FILE="/etc/bash_completion.d/thomasfire"

echo "🚀 Iniciando instalación de thomasfire..."

# Detectar el gestor de paquetes
if command -v apt-get &> /dev/null; then
    PKG_MANAGER="apt-get"
    INSTALL_CMD="sudo apt-get install -y"
elif command -v dnf &> /dev/null; then
    PKG_MANAGER="dnf"
    INSTALL_CMD="sudo dnf install -y"
elif command -v yum &> /dev/null; then
    PKG_MANAGER="yum"
    INSTALL_CMD="sudo yum install -y"
else
    echo "❌ No se detectó un gestor de paquetes compatible (apt, dnf o yum)."
    exit 1
fi

echo "📦 Instalando dependencias necesarias..."

# Instalar firewalld y bash-completion si no están presentes
if ! command -v firewall-cmd &> /dev/null; then
    echo "➡️ Instalando firewalld..."
    $INSTALL_CMD firewalld
    sudo systemctl enable firewalld
    sudo systemctl start firewalld
fi

if ! rpm -q bash-completion &> /dev/null && ! dpkg -l | grep -q bash-completion; then
    echo "➡️ Instalando bash-completion..."
    $INSTALL_CMD bash-completion
fi

# Crear el script principal
echo "📝 Creando script thomasfire en $SCRIPT_PATH"
sudo tee $SCRIPT_PATH > /dev/null << 'EOF'
#!/bin/bash

SCRIPT_PATH="/usr/local/bin/thomasfire"
COMPLETION_FILE="/etc/bash_completion.d/thomasfire"

# Función para mostrar el menú
function menu() {
    while true; do
        clear
        echo "=============================="
        echo "   GESTIÓN DE FIREWALL-CMD"
        echo "=============================="
        echo "1) Agregar regla (puerto/protocolo)"
        echo "2) Quitar regla (puerto/protocolo)"
        echo "3) Listar reglas activas en firewalld"
        echo "4) Listar puertos abiertos en el sistema"
        echo "5) Recargar firewall"
        echo "6) Salir"
        echo "=============================="
        read -p "Elige una opción: " opcion

        case \$opcion in
            1)
                read -p "Ingresa el puerto (ej: 5667): " puerto
                read -p "Protocolo (tcp/udp): " proto
                sudo firewall-cmd --zone=public --permanent --add-port=\${puerto}/\${proto}
                echo "✅ Regla agregada: \$puerto/\$proto"
                ;;
            2)
                read -p "Ingresa el puerto (ej: 5667): " puerto
                read -p "Protocolo (tcp/udp): " proto
                sudo firewall-cmd --zone=public --permanent --remove-port=\${puerto}/\${proto}
                echo "❌ Regla eliminada: \$puerto/\$proto"
                ;;
            3)
                echo "📋 Reglas actuales en zona public:"
                sudo firewall-cmd --zone=public --list-ports
                ;;
            4)
                echo "📡 Puertos abiertos en escucha:"
                if command -v ss &> /dev/null; then
                    sudo ss -tulnp
                else
                    sudo netstat -tulnp
                fi
                ;;
            5)
                sudo firewall-cmd --reload
                echo "🔄 Firewall recargado."
                ;;
            6)
                echo "👋 Saliendo..."
                exit 0
                ;;
            *)
                echo "⚠️ Opción inválida."
                ;;
        esac
        echo ""
        read -p "Presiona [Enter] para continuar..."
    done
}

# Si se pasan parámetros, ejecutamos comandos directos
if [[ $# -gt 0 ]]; then
    case "$1" in
        add)
            sudo firewall-cmd --zone=public --permanent --add-port=${2}/${3}
            echo "✅ Regla agregada: $2/$3"
            ;;
        remove)
            sudo firewall-cmd --zone=public --permanent --remove-port=${2}/${3}
            echo "❌ Regla eliminada: $2/$3"
            ;;
        list)
            sudo firewall-cmd --zone=public --list-ports
            ;;
        abiertos)
            echo "📡 Puertos abiertos en escucha:"
            if command -v ss &> /dev/null; then
                sudo ss -tulnp
            else
                sudo netstat -tulnp
            fi
            ;;
        reload)
            sudo firewall-cmd --reload
            echo "🔄 Firewall recargado."
            ;;
        borrar)
            echo "🗑 Eliminando thomasfire..."
            sudo rm -f "$SCRIPT_PATH"
            sudo rm -f "$COMPLETION_FILE"
            echo "✅ thomasfire desinstalado correctamente."
            ;;
        *)
            echo "Uso: thomasfire [add|remove|list|abiertos|reload|borrar] [puerto] [tcp/udp]"
            ;;
    esac
else
    menu
fi
EOF

# Dar permisos de ejecución
sudo chmod +x $SCRIPT_PATH

# Crear archivo de autocompletado
echo "⚙️ Configurando autocompletado en $COMPLETION_FILE"
sudo tee $COMPLETION_FILE > /dev/null << 'EOF'
_thomasfire() {
    local cur prev opts
    COMPREPLY=()
    cur="${COMP_WORDS[COMP_CWORD]}"
    opts="add remove list abiertos reload borrar"

    if [[ ${COMP_CWORD} == 1 ]]; then
        COMPREPLY=( $(compgen -W "${opts}" -- ${cur}) )
        return 0
    elif [[ ${COMP_CWORD} == 3 ]]; then
        COMPREPLY=( $(compgen -W "tcp udp" -- ${cur}) )
        return 0
    fi
}
complete -F _thomasfire thomasfire
EOF

# Recargar bash_completion si existe
if [ -f /etc/bash_completion ]; then
    source /etc/bash_completion
fi

echo "✅ Instalación completa."
echo ""
echo "Puedes usar el comando: thomasfire"
echo "Ejemplos:"
echo "   thomasfire add 5667 udp"
echo "   thomasfire remove 5667 udp"
echo "   thomasfire list"
echo "   thomasfire abiertos"
echo "   thomasfire reload"
echo "   thomasfire borrar"
echo "   thomasfire   (para abrir menú interactivo)"
