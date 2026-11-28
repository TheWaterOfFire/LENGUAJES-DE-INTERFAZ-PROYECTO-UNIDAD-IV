# Estación de monitoreo (simulado con USB)

Roman Llanes Oliver Uriel.

Proyecto de la Unidad 4 de **Lenguajes de Interfaz**, TecNM Campus Culiacán.
 
Programa en ensamblador MASM x86 de 32 bits que detecta la conexión de una memoria USB y lee las temperaturas simuladas de `lecturas.csv`. Muestra cada lectura con colores según el estado del proceso y guarda los resultados en la misma memoria.
 
## Archivos
 
| Archivo | Descripción |
|---|---|
| `EstacionMonitoreo.asm` | Programa principal (MASM + Irvine32) |
| `sensor_util.c` | Validación de temperaturas en C (programación híbrida, STDCALL) |
| `sensor.ini` | Perfil: nombre del sitio e intervalo entre lecturas |
| `lecturas.csv` | Mediciones simuladas |
| `resultados.csv` | Archivo generado por el programa |
 
## Requisitos
 
- Windows y Visual Studio con la plantilla de proyecto de **Irvine32**
- Plataforma **x86** (Win32)
## Compilación
 
1. Abre el proyecto de Irvine32 y agrega `EstacionMonitoreo.asm` y `sensor_util.c`.
2. Selecciona la plataforma x86 y compila.
> Para compilar solo en ensamblador, cambia `USAR_MODULO_C = 1` a `0` al inicio del `.asm`.
 
## Uso
 
1. Copia `sensor.ini` y `lecturas.csv` a la raíz de la memoria USB.
2. Ejecuta el programa con la memoria **desconectada**.
3. Conecta la memoria. El proceso inicia solo:
   - `Esperando memoria USB...`
   - `USB detectada: Tanque_A`
   - `Leyendo archivo...`
   - `Lectura N: xx.x C`
   - `Proceso terminado. Puede retirar la USB.`
4. Retira la memoria para volver a la espera. Presiona **ESC** para salir.
Si `lecturas.csv` falta o no se puede escribir `resultados.csv`, el error se muestra en rojo.
 
