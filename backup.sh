#!/bin/bash

# =====================================================
# VARIABLES
# =====================================================
FECHA=$(date +"%Y%m%d_%H%M%S")

BACKUP_NAME="backup_${FECHA}.zip"

LOG_DIR="$HOME/logs"
# Mejora 1: Log único por ejecución
LOG_FILE="$LOG_DIR/backup_${FECHA}.log"

ORIGEN=$1
DESTINO=$2

BACKUP_FILE="$DESTINO/$BACKUP_NAME"

# =====================================================
# FUNCIONES
# =====================================================

crear_log() {
    mkdir -p "$LOG_DIR"
}

registrar_log() {
    NIVEL=$1
    MENSAJE=$2
    echo "$(date '+%Y-%m-%d %H:%M:%S') [$NIVEL] $MENSAJE" >> "$LOG_FILE"
}

# =====================================================
# MEJORA 4
# Validar si el comando zip existe dentro del container o la distribución
# =====================================================

validar_zip() {
    if ! command -v zip >/dev/null 2>&1
    then
        echo ""
        echo "Error: El comando zip no está instalado."
        registrar_log ERROR "Comando zip no encontrado."
        exit 6
    fi
    registrar_log INFO "Comando zip encontrado."
}

# =====================================================
# MEJORA 2
# Sobre la validación de los parámetros ingresados en el script,
# se requiere agregar validaciones a nivel de tipo de dato, “expresiones regulares”
# =====================================================

validar_parametros() {

    if [ $# -ne 2 ]
    then
        echo ""
        echo "Error: Número de parámetros incorrecto."
        echo "Uso: $0 <origen> <destino>"
        registrar_log ERROR "Número de parámetros incorrecto."
        exit 2
    fi

    # Expresión regular para rutas Linux
    REGEX_RUTA='^[/A-Za-z0-9._-]+([/A-Za-z0-9._ -]*)?$'

    if ! [[ "$ORIGEN" =~ $REGEX_RUTA ]]
    then
        echo ""
        echo "ERROR: Ruta de origen inválida."
        registrar_log ERROR "Ruta origen inválida: $ORIGEN"
        exit 2
    fi

    if ! [[ "$DESTINO" =~ $REGEX_RUTA ]]
    then
        echo ""
        echo "ERROR: Ruta de destino inválida."
        registrar_log ERROR "Ruta destino inválida: $DESTINO"
        exit 2
    fi

    registrar_log INFO "Parámetros validados correctamente."
}

# =====================================================
# MEJORA 3
# Agregar validaciones de permisos de lectura
# =====================================================

validar_origen() {

    if [ ! -d "$ORIGEN" ]
    then
        echo ""
        echo "Error: Directorio de origen inexistente."
        registrar_log ERROR "Origen inexistente: $ORIGEN"
        exit 3
    fi

    # Mejora 3: Permisos de lectura
    if [ ! -r "$ORIGEN" ]
    then
        echo ""
        echo "ERROR: Sin permisos de lectura sobre el origen."
        registrar_log ERROR "Sin permisos de lectura en origen: $ORIGEN"
        exit 7
    fi

    registrar_log INFO "Origen validado correctamente."
}

# =====================================================
# MEJORA 3
# Agregar validaciones de permisos de escritura
# =====================================================

validar_destino() {

    if [ ! -d "$DESTINO" ]
    then
        echo ""
        registrar_log WARN "Destino inexistente: $DESTINO"
        echo "Creando directorio destino: $DESTINO"
        mkdir -p "$DESTINO"

        if [ $? -ne 0 ]
        then
            registrar_log ERROR "No fue posible crear el directorio destino."
            exit 1
        fi
        registrar_log INFO "Destino creado: $DESTINO"
    fi

    # Mejora 3: Permisos de escritura
    if [ ! -w "$DESTINO" ]
    then
        echo ""
        echo "ERROR: Sin permisos de escritura sobre el destino."
        registrar_log ERROR "Sin permisos de escritura en destino: $DESTINO"
        exit 8
    fi

    registrar_log INFO "Destino validado correctamente."
}

verificar_espacio() {

    ESPACIO_REQUERIDO=$(du -sb "$ORIGEN" | awk '{print $1}')
    ESPACIO_DISPONIBLE=$(df -B1 "$DESTINO" | tail -1 | awk '{print $4}')

    registrar_log INFO "Espacio requerido: $ESPACIO_REQUERIDO"
    registrar_log INFO "Espacio disponible: $ESPACIO_DISPONIBLE"

    if [ "$ESPACIO_DISPONIBLE" -lt "$ESPACIO_REQUERIDO" ]
    then
        echo ""
        echo "ERROR: Espacio insuficiente."
        registrar_log ERROR "Espacio insuficiente."
        exit 4
    fi

    registrar_log INFO "Espacio suficiente para el backup."
}

crear_backup_zip() {
    registrar_log INFO "Iniciando compresión."

    zip -r "$BACKUP_FILE" "$ORIGEN" > /dev/null 2>&1

    if [ $? -ne 0 ]
    then
        registrar_log ERROR "Error durante la compresión."
        exit 5
    fi
}

verificar_backup() {

    if [ -f "$BACKUP_FILE" ]
    then
        echo ""
        echo "Backup generado correctamente."
        echo "$BACKUP_FILE"
        registrar_log INFO "Backup generado correctamente."
        exit 0
    else
        echo ""
        echo "ERROR: Backup no generado."
        registrar_log ERROR "Error generando backup."
        exit 5
    fi
}

# =====================================================
# MAIN
# =====================================================

crear_log

registrar_log INFO "Inicio del proceso de backup"

validar_zip

validar_parametros "$@"

validar_origen

validar_destino

verificar_espacio

crear_backup_zip

verificar_backup