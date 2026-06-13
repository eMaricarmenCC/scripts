#!/bin/bash

# =====================================================
# VARIABLES
# =====================================================

FECHA=$(date +"%Y%m%d_%H%M%S")

BACKUPS_A_ELIMINAR=2
LOGS_A_CONSERVAR=3

BACKUP_DIR=$1
LOG_DIR=$2

LOG_FILE="limpieza_${FECHA}.log"

BACKUPS_ELIMINADOS=()
LOGS_ELIMINADOS=()

# =====================================================
# FUNCIONES
# =====================================================
crear_log() {
    if [ ! -d "$LOG_DIR" ]
    then
        mkdir -p "$LOG_DIR" 2>/dev/null
    fi

    LOG_FILE="$LOG_DIR/$LOG_FILE"
    touch "$LOG_FILE" 2>/dev/null
}

registrar_log() {
    NIVEL=$1
    MENSAJE=$2
    echo "$(date '+%Y-%m-%d %H:%M:%S') [$NIVEL] $MENSAJE" >> "$LOG_FILE"
}

# =====================================================
# validar_directorios()
# =====================================================
validar_directorios() {
    if [ ! -d "$BACKUP_DIR" ]
    then
        echo ""
        echo "ERROR: Directorio de backups inexistente."
        exit 1
    fi

    if [ ! -d "$LOG_DIR" ]
    then
        echo ""
        echo "ERROR: Directorio de logs inexistente."
        exit 2
    fi
}

# =====================================================
# validar_permisos()
# =====================================================
validar_permisos() {

    if [ ! -r "$BACKUP_DIR" ] || [ ! -r "$LOG_DIR" ]
    then
        echo ""
        echo "ERROR: Sin permisos de lectura."
        registrar_log ERROR "Sin permisos de lectura."
        exit 3
    fi

    if [ ! -w "$BACKUP_DIR" ] || [ ! -w "$LOG_DIR" ]
    then
        echo ""
        echo "ERROR: Sin permisos de eliminación."
        registrar_log ERROR "Sin permisos de eliminación."
        exit 4
    fi
}

# =====================================================
# validar_parametros()
# =====================================================
validar_parametros() {

    if [ $# -ne 2 ]
    then
        echo ""
        echo "Uso: $0 <directorio_backups> <directorio_logs>"
        exit 9
    fi

    REGEX_RUTA='^[/A-Za-z0-9._ -]+$'

    if ! [[ "$BACKUP_DIR" =~ $REGEX_RUTA ]]
    then
        echo ""
        echo "ERROR: Ruta de backups inválida."
        exit 10
    fi

    if ! [[ "$LOG_DIR" =~ $REGEX_RUTA ]]
    then
        echo ""
        echo "ERROR: Ruta de logs inválida."
        exit 10
    fi
}

# =====================================================
# obtener_backups()
# =====================================================
obtener_backups() {
    find "$BACKUP_DIR" \
        -maxdepth 1 \
        -type f \
        -name "backup_*.zip" \
        -printf "%T@ %p\n" 2>/dev/null | sort -n
}

# =====================================================
# eliminar_backups_antiguos()
# =====================================================
eliminar_backups_antiguos() {
    registrar_log INFO "Procesando backups."
    mapfile -t ARCHIVOS_BACKUP < <(obtener_backups)

    if [ $? -ne 0 ]
    then
        echo ""
        echo "ERROR: Error al listar backups."
        registrar_log ERROR "Error al listar backups."
        exit 5
    fi

    TOTAL=${#ARCHIVOS_BACKUP[@]}

    if [ "$TOTAL" -eq 0 ]
    then
        echo ""
        echo "WARN: No se encontraron backups."
        registrar_log WARN "No se encontraron backups."
        return
    fi

    ELIMINAR=$BACKUPS_A_ELIMINAR

    if [ "$TOTAL" -lt "$BACKUPS_A_ELIMINAR" ]
    then
        ELIMINAR=$TOTAL
    fi

    for ((i=0; i<ELIMINAR; i++))
    do
        ARCHIVO=$(echo "${ARCHIVOS_BACKUP[$i]}" | cut -d' ' -f2-)
        rm -f "$ARCHIVO"
        if [ $? -ne 0 ]
        then
            echo ""
            echo "ERROR: Error eliminando backup: $ARCHIVO"
            registrar_log ERROR "Error eliminando backup: $ARCHIVO"
            exit 6
        fi
        echo ""
        echo "INFO: Backup eliminado: $ARCHIVO"
        registrar_log INFO "Backup eliminado: $ARCHIVO"
        BACKUPS_ELIMINADOS+=("$ARCHIVO")
    done
}

# =====================================================
# obtener_logs()
# =====================================================
obtener_logs() {

    find "$LOG_DIR" \
        -maxdepth 1 \
        -type f \
        -name "*.log" \
        ! -name "$(basename "$LOG_FILE")" \
        -printf "%T@ %p\n" 2>/dev/null | sort -n
}

# =====================================================
# eliminar_logs_antiguos()
# =====================================================
eliminar_logs_antiguos() {
    registrar_log INFO "Procesando logs."
    mapfile -t ARCHIVOS_LOG < <(obtener_logs)

    if [ $? -ne 0 ]
    then
        echo ""
        echo "ERROR: Error al listar logs."
        registrar_log ERROR "Error al listar logs."
        exit 7
    fi

    TOTAL=${#ARCHIVOS_LOG[@]}

    if [ "$TOTAL" -eq 0 ]
    then
        echo ""
        echo "WARN: No se encontraron logs."
        registrar_log WARN "No se encontraron logs."
        return
    fi

    ELIMINAR=$((TOTAL - LOGS_A_CONSERVAR))

    if [ "$ELIMINAR" -le 0 ]
    then
        echo ""
        echo "INFO: No existen logs excedentes."
        registrar_log INFO "No existen logs excedentes."
        return
    fi

    for ((i=0; i<ELIMINAR; i++))
    do
        ARCHIVO=$(echo "${ARCHIVOS_LOG[$i]}" | cut -d' ' -f2-)

        rm -f "$ARCHIVO"

        if [ $? -ne 0 ]
        then
            echo "ERROR: Error eliminando log: $ARCHIVO"
            registrar_log ERROR "Error eliminando log: $ARCHIVO"
            exit 8
        fi

        echo "INFO: Log eliminado: $ARCHIVO"
        registrar_log INFO "Log eliminado: $ARCHIVO"

        LOGS_ELIMINADOS+=("$ARCHIVO")
    done
}

# =====================================================
# mostrar_resumen()
# =====================================================
mostrar_resumen() {

    echo ""
    echo "=================================="
    echo "RESUMEN DE EJECUCIÓN"
    echo "=================================="
    echo ""
    echo "Backups eliminados:"

    if [ ${#BACKUPS_ELIMINADOS[@]} -eq 0 ]
    then
        echo "Ninguno"
    else
        printf '%s\n' "${BACKUPS_ELIMINADOS[@]}"
    fi

    echo ""
    echo "Logs eliminados:"

    if [ ${#LOGS_ELIMINADOS[@]} -eq 0 ]
    then
        echo "Ninguno"
    else
        printf '%s\n' "${LOGS_ELIMINADOS[@]}"
    fi

    echo ""
    echo "Log de ejecución:"
    echo "$LOG_FILE"

    registrar_log INFO "Proceso finalizado correctamente."
}

# =====================================================
# MAIN
# =====================================================
main() {

    validar_parametros "$@"

    validar_directorios

    crear_log

    registrar_log INFO "Inicio del proceso"

    validar_permisos

    eliminar_backups_antiguos

    eliminar_logs_antiguos

    mostrar_resumen

    exit 0
}

main "$@"