# Demostración de Alta Disponibilidad - PostgreSQL

Este script demuestra la replicación master-slave de PostgreSQL con pruebas de failover.

## Requisitos

- Todos los contenedores deben estar corriendo:
  ```bash
  docker-compose -f docker-compose.ha.yml up -d
  ```

- Verificar que los 4 nodos de base de datos estén activos:
  ```bash
  docker ps | grep db-
  ```

## Ejecutar la Demostración

```bash
./demo-profesor-db.sh
```

## ¿Qué hace el script?

### A) Explicación de la Tecnología

Muestra la arquitectura del clúster PostgreSQL:
- **1 Maestro (db-1)**: Acepta escrituras y lecturas
- **3 Esclavos (db-2, db-3, db-4)**: Solo lecturas, replican del maestro
- **Replicación Streaming Asíncrona**: Cambios se transmiten en tiempo real
- **HAProxy**: Balancea lecturas entre los 4 nodos

### B) Crear Dato y Verificar Replicación

1. Crea una tabla de prueba en el maestro
2. Inserta un dato con todos los nodos activos
3. Verifica que el dato se replicó a todos los nodos esclavos

### C) Desmontar 1 Nodo Esclavo

1. Detiene `db-2`
2. Inserta un nuevo dato
3. Verifica que se replicó a los nodos restantes (db-3 y db-4)
4. **Demuestra**: El sistema funciona con 3 nodos (1 maestro + 2 esclavos)

### D) Desmontar 2do Nodo Esclavo

1. Detiene `db-3` (ahora hay 2 nodos caídos)
2. Inserta un nuevo dato
3. Verifica que se replicó al nodo restante (db-4)
4. **Demuestra**: El sistema funciona con 2 nodos (1 maestro + 1 esclavo)

### Extra) Desmontar Último Esclavo

1. Detiene `db-4` (todos los esclavos caídos)
2. Inserta un nuevo dato SOLO en el maestro
3. **Demuestra**: El sistema funciona solo con el maestro

### E) Restaurar Todos los Nodos

1. Reinicia todos los nodos esclavos (db-2, db-3, db-4)
2. Espera 15 segundos para sincronización
3. Verifica que TODOS los datos insertados estén en TODOS los nodos
4. **Demuestra**: Los nodos se sincronizan automáticamente al restaurarse

## Configuración Actual

```yaml
Usuario PostgreSQL: postgres
Base de datos: spree_starter_development
Nodos:
  - db-1 (Maestro): Escrituras + Lecturas
  - db-2 (Esclavo): Solo Lecturas
  - db-3 (Esclavo): Solo Lecturas
  - db-4 (Esclavo): Solo Lecturas
```

## Ventajas Demostradas

1. ✅ **Alta Disponibilidad**: El sistema funciona incluso si caen 3 de 4 nodos
2. ✅ **Replicación Automática**: Los cambios se propagan automáticamente
3. ✅ **Sincronización al Restaurar**: Los nodos caídos se ponen al día al reiniciarse
4. ✅ **Balanceo de Carga**: HAProxy distribuye las lecturas entre todos los nodos
5. ✅ **Tolerancia a Fallos**: El sistema nunca se detiene completamente

## Notas Importantes

- El script es **interactivo** - presiona ENTER para avanzar entre pasos
- Los datos de prueba se limpian automáticamente al finalizar
- El script NO afecta datos de producción (usa tabla temporal)
- Colores en la salida ayudan a identificar éxitos (verde) y fallos (rojo)

## Troubleshooting

Si el script falla:

1. Verifica que todos los contenedores estén corriendo:
   ```bash
   docker-compose -f docker-compose.ha.yml ps
   ```

2. Reinicia los contenedores si es necesario:
   ```bash
   docker-compose -f docker-compose.ha.yml restart db-1 db-2 db-3 db-4
   ```

3. Espera que todos los nodos estén "healthy":
   ```bash
   docker ps | grep db-
   ```

4. Vuelve a ejecutar el script
