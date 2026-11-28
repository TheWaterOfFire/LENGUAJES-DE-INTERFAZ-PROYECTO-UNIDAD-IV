

#pragma runtime_checks("", off)

#ifdef __cplusplus
extern "C" {
#endif

/*
 * Devuelve 1 si texto[0..longitud-1] es una temperatura con el formato
 *   [+|-]digitos[.digitos]   (punto decimal, maximo 15 caracteres)
 * y 0 en cualquier otro caso (por ejemplo, el encabezado temperatura_c).
 */
int __stdcall ValidarTemperatura(const char *texto, int longitud)
{
    int i = 0;
    int enteros = 0;
    int decimales = 0;
    int punto = 0;

    if (texto == 0 || longitud <= 0 || longitud > 15)
        return 0;

    if (texto[0] == '-' || texto[0] == '+')
        i = 1;

    for (; i < longitud; i++) {
        char c = texto[i];
        if (c == '.') {
            if (punto)
                return 0;          /* dos puntos decimales */
            punto = 1;
        } else if (c >= '0' && c <= '9') {
            if (punto)
                decimales++;
            else
                enteros++;
        } else {
            return 0;              /* caracter no permitido */
        }
    }

    if (enteros == 0)
        return 0;                  /* ".5" o "-" no se aceptan */
    if (punto && decimales == 0)
        return 0;                  /* "24." no se acepta */
    return 1;
}

#ifdef __cplusplus
}
#endif
