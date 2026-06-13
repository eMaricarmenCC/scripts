#!/bin/bash

# =====================================================
# VARIABLES
# =====================================================

FECHA=$(date +"%Y%m%d_%H%M%S")

BACKUPS_A_ELIMINAR=2
LOGS_A_CONSERVAR=3

TIPO=$1
BACKUP_DIR=$2
LOG_DIR=$3

LOG_FILE=""
BACKUPS_ELIMINADOS=()
LOGS_ELIMINADOS=()

# =====================================================
# LOG
# =====================================================

crear_log() {

    if [ -z "$LOG_DIR" ]; then
        return
    fi

    mkdir -p "$LOG_DIR" 2>/dev/null

    LOG_FILE="$LOG_DIR/limpieza_${FECHA}.log"
    touch "$LOG_FILE" 2>/dev/null
}

registrar_log() {
    if [ -z "$LOG_FILE" ]; then
        return
    fi

    echo "$(date '+%Y-%m-%d %H:%M:%S') [$1] $2" >> "$LOG_FILE"
}

# =====================================================
# VALIDACIÓN DE PARÁMETROS
# =====================================================

validar_parametros() {

    if [ $# -lt 2 ] || [ $# -gt 3 ]; then
        echo ""
        echo "USO:"
        echo "  $0 1 <backup_dir> <log_dir>  -> backups + logs"
        echo "  $0 2 <backup_dir>            -> solo backups"
        echo "  $0 3 <log_dir>               -> solo logs"
        exit 9
    fi

    REGEX_RUTA='^[/A-Za-z0-9._ -]+$'

    if [[ "$TIPO" != "1" && "$TIPO" != "2" && "$TIPO" != "3" ]]; then
        echo "ERROR: tipo inválido (1,2,3)"
        exit 10
    fi

    # Tipo 1
    if [ "$TIPO" = "1" ]; then
        LOG_DIR=$3

    # Tipo 2
    elif [ "$TIPO" = "2" ]; then
        LOG_DIR=""
    
    # Tipo 3
    elif [ "$TIPO" = "3" ]; then
        BACKUP_DIR=""
        LOG_DIR=$2
    fi

    # Validaciones rutas
    if [ -n "$BACKUP_DIR" ] && ! [[ "$BACKUP_DIR" =~ $REGEX_RUTA ]]; then
        echo "ERROR: ruta backup inválida"
        exit 10
    fi

    if [ -n "$LOG_DIR" ] && ! [[ "$LOG_DIR" =~ $REGEX_RUTA ]]; then
        echo "ERROR: ruta log inválida"
        exit 10
    fi
}

# =====================================================
# VALIDACIONES DIRECTORIOS
# =====================================================

validar_directorios() {

    if [ -n "$BACKUP_DIR" ] && [ ! -d "$BACKUP_DIR" ]; then
        echo "ERROR: backup dir no existe"
        exit 1
    fi

    if [ -n "$LOG_DIR" ] && [ ! -d "$LOG_DIR" ]; then
        echo "ERROR: log dir no existe"
        exit 2
    fi
}

validar_permisos() {

    if [ -n "$BACKUP_DIR" ]; then
        [ ! -r "$BACKUP_DIR" ] && exit 3
        [ ! -w "$BACKUP_DIR" ] && exit 4
    fi

    if [ -n "$LOG_DIR" ]; then
        [ ! -r "$LOG_DIR" ] && exit 3
        [ ! -w "$LOG_DIR" ] && exit 4
    fi
}

# =====================================================
# BACKUPS
# =====================================================

obtener_backups() {
    find "$BACKUP_DIR" -maxdepth 1 -type f -name "backup_*.zip" -printf "%T@ %p\n" | sort -n
}

eliminar_backups_antiguos() {

    registrar_log INFO "Eliminando backups..."

    mapfile -t ARCHIVOS < <(obtener_backups)

    TOTAL=${#ARCHIVOS[@]}
    [ "$TOTAL" -eq 0 ] && return

    ELIMINAR=$BACKUPS_A_ELIMINAR
    [ "$TOTAL" -lt "$ELIMINAR" ] && ELIMINAR=$TOTAL

    for ((i=0;i<ELIMINAR;i++)); do
        FILE=$(echo "${ARCHIVOS[$i]}" | cut -d' ' -f2-)
        rm -f "$FILE"
        registrar_log INFO "Backup eliminado: $FILE"
        BACKUPS_ELIMINADOS+=("$FILE")
    done
}

# =====================================================
# LOGS
# =====================================================

obtener_logs() {
    find "$LOG_DIR" -maxdepth 1 -type f -name "*.log" ! -name "$(basename "$LOG_FILE")" -printf "%T@ %p\n" | sort -n
}

eliminar_logs_antiguos() {

    registrar_log INFO "Eliminando logs..."

    mapfile -t ARCHIVOS < <(obtener_logs)

    TOTAL=${#ARCHIVOS[@]}
    [ "$TOTAL" -eq 0 ] && return

    ELIMINAR=$((TOTAL - LOGS_A_CONSERVAR))
    [ "$ELIMINAR" -le 0 ] && return

    for ((i=0;i<ELIMINAR;i++)); do
        FILE=$(echo "${ARCHIVOS[$i]}" | cut -d' ' -f2-)
        rm -f "$FILE"
        registrar_log INFO "Log eliminado: $FILE"
        LOGS_ELIMINADOS+=("$FILE")
    done
}

# =====================================================
# RESUMEN
# =====================================================

mostrar_resumen() {

    echo ""
    echo "===== RESUMEN ====="

    echo "Backups eliminados:"
    printf '%s\n' "${BACKUPS_ELIMINADOS[@]}"

    echo "Logs eliminados:"
    printf '%s\n' "${LOGS_ELIMINADOS[@]}"

    echo "Log: $LOG_FILE"
}

# =====================================================
# MAIN
# =====================================================

main() {

    validar_parametros "$@"
    validar_directorios
    crear_log

    registrar_log INFO "Inicio del proceso. Tipo: $TIPO"

    validar_permisos

    case "$TIPO" in

        1)
            registrar_log INFO "Ejecutando: eliminación de BACKUPS + LOGS"
            eliminar_backups_antiguos
            eliminar_logs_antiguos
            ;;

        2)
            registrar_log INFO "Ejecutando: solo BACKUPS"
            eliminar_backups_antiguos
            ;;

        3)
            registrar_log INFO "Ejecutando: solo LOGS"
            eliminar_logs_antiguos
            ;;

        *)
            echo ""
            echo "===================================="
            echo "ERROR: TIPO INVÁLIDO"
            echo "===================================="
            echo "Valores permitidos:"
            echo "  1 -> eliminar backups y logs"
            echo "  2 -> solo eliminar backups"
            echo "  3 -> solo eliminar logs"
            echo "===================================="
            exit 11
            ;;
    esac

    mostrar_resumen

    exit 0
}

main "$@"