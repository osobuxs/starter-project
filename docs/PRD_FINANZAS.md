# PRD: Finanzas — Módulo de finanzas personales

## Problema

El usuario necesita registrar sus finanzas personales dentro de MultiApp: cuánto le ingresa, cuánto gasta, en qué y cómo pagó. Hoy no hay forma de anotar movimientos ni de ver, por mes o por cualquier período, el balance, la distribución de los gastos por categoría y por medio de pago, ni de comparar períodos entre sí.

## Solución

Un módulo nuevo, **Finanzas**, disponible solo para usuarios logueados. Cada usuario ve y gestiona únicamente sus propios datos. Tiene tres solapas en la barra inferior: **Ingresos**, **Egresos** y **Resumen**, y una pantalla de configuración (engranaje ⚙️) para categorías y billeteras.

## Glosario

- **Movimiento:** un ingreso o un egreso.
- **Categoría:** agrupa movimientos de un mismo tipo (por ejemplo, "Alquiler" o "Sueldo"). La crea el usuario.
- **Billetera:** cuenta o app con la que se paga una transferencia (por ejemplo, "Mercado Pago"). La crea el usuario.
- **Período:** rango de fechas que filtra listas y resumen: mes, semana (lunes a domingo), rango de días o global.
- **Balance:** ingresos − egresos del período.
- **Período comparado:** el período contra el que se compara el principal. Por defecto es el anterior; el usuario puede elegir otro.

---

## 0. Reglas generales

### Montos

- El usuario escribe solo números. Los separadores de miles se insertan solos mientras escribe (`1500` → `$ 1.500`).
- Los centavos son opcionales al escribir: se habilita una coma y como máximo dos dígitos después. Al salir del campo se completa siempre a dos decimales (`$ 1.500,00`).
- Se guardan como **centavos enteros** (`150000`). Todas las sumas, porcentajes y variaciones se calculan sobre enteros, sin `double`.

| Regla | Valor |
| --- | --- |
| Tipo (Dart / Firestore) | `int` (centavos) |
| Mínimo | `1` ($ 0,01). No se aceptan 0 ni negativos |
| Máximo | `99999999999` ($ 999.999.999,99) |
| Entrada | Teclado numérico. Solo dígitos y una coma; no se puede escribir `-` |
| Formato de salida | `$ 1.234,56` (locale `es_AR`) |

### Fecha y hora

- Checkbox **"Usar fecha y hora actual"**, marcado por defecto.
- Al destildarlo aparecen dos campos: **Fecha**, que abre un calendario, y **Hora**, que abre un selector de hora.
- `occurredAt` (`Timestamp`): fecha y hora del movimiento, actual o elegida.
- `createdAt` / `updatedAt` (`Timestamp`): cuándo se cargó y cuándo se editó por última vez.
- Validación: `occurredAt` no puede ser anterior al 01/01/2000 ni posterior al momento de guardar.

### Textos

- Se recortan los espacios al principio y al final. Un texto hecho solo de espacios cuenta como vacío.
- Los límites de largo se aplican en la app (contador visible) y en las reglas de Firestore.

---

## 1. Configuración (engranaje ⚙️)

Se abre desde el ícono ⚙️ arriba a la derecha en Ingresos y en Egresos. Tiene tres pestañas.

### 1a / 1b. Categorías de ingreso y de egreso

**Lista:** cada categoría muestra su punto de color, nombre, total del mes en curso y cantidad de movimientos. Botón `+` para crear; tocar una categoría la edita.

| Campo | Tipo | Obligatorio | Validación |
| --- | --- | --- | --- |
| Nombre | `String` | Sí | 1–40 caracteres. Único dentro del mismo tipo, sin distinguir mayúsculas ni tildes ("Kiosco" = "kiosco") |
| Color | `int` (ARGB) | Sí | Uno de una paleta fija de 12 colores |
| Tipo | enum `income` / `expense` | Automático | Lo define la pestaña |

- Borrar pide confirmación. Los movimientos de una categoría borrada se conservan y se muestran como **"Sin categoría"**.
- El usuario arranca sin categorías.

### 1c. Billeteras

**Lista:** nombre y cantidad de egresos pagados con esa billetera. Botón `+` para crear; tocar una billetera la edita.

| Campo | Tipo | Obligatorio | Validación |
| --- | --- | --- | --- |
| Nombre | `String` | Sí | 1–30 caracteres. Único, sin distinguir mayúsculas ni tildes |

- Borrar pide confirmación. Los egresos de una billetera borrada se conservan y se muestran como **"Billetera eliminada"**.

---

## 2. Solapa Ingresos

- **Encabezado:** filtro de período (Mes / Semana / Rango / Global; por defecto, el mes en curso), total ingresado del filtro y engranaje ⚙️.
- **Lista:** de más nuevo a más viejo. Cada fila muestra monto, descripción, categoría con su color, y fecha y hora.
- **Estado vacío:** mensaje y acceso directo para cargar el primer ingreso (o crear la primera categoría si no hay ninguna).

### Formulario (alta y edición)

| Campo | Tipo | Obligatorio | Validación |
| --- | --- | --- | --- |
| Monto | `int` centavos | Sí | Sección 0 |
| Categoría | `String` (id) | Sí | Dropdown con las categorías de ingreso + **"+ Nueva categoría"**, que la crea sin salir del formulario |
| Descripción | `String` | Sí | 1–120 caracteres |
| Fecha y hora | `Timestamp` | Sí | Checkbox y selectores de la sección 0 |

Los ingresos no llevan medio de pago, billetera, destinatario ni comprobante.

### Detalle

Al tocar un ingreso: monto, categoría, descripción, fecha y hora, y fecha de carga. Acciones **Editar** y **Borrar** (con confirmación).

---

## 3. Solapa Egresos

- **Encabezado:** igual que Ingresos, con el total gastado.
- **Lista:** como Ingresos, más el ícono del medio de pago (💵 efectivo / 🏦 transferencia) y un 📎 si tiene comprobante.

### Formulario (alta y edición)

| Campo | Tipo | Obligatorio | Validación |
| --- | --- | --- | --- |
| Monto | `int` centavos | Sí | Sección 0 |
| Categoría | `String` (id) | Sí | Dropdown de categorías de egreso + "+ Nueva categoría" |
| Descripción | `String` | Sí | 1–120 caracteres |
| Fecha y hora | `Timestamp` | Sí | Sección 0 |
| Medio de pago | enum `cash` / `transfer` | Sí | Selector Efectivo / Transferencia, sin valor por defecto |
| Billetera | `String?` (id) | Sí, si es transferencia | Dropdown de billeteras + "+ Nueva billetera". Con efectivo se oculta y se guarda `null` |
| Destinatario | `String?` | No | Hasta 60 caracteres. Para efectivo y para transferencia |
| Comprobante | imagen | No | Cámara o galería. JPG o PNG. Se comprime antes de subir (lado mayor 1600 px). Hasta 5 MB después de comprimir |

### Comprobante

- Se guarda en Firebase Storage en `users/{uid}/finance_receipts/{movementId}.jpg`.
- El egreso se guarda al instante. La imagen se sube en segundo plano y la fila muestra "subiendo…" hasta que termina. Sin conexión, la subida se reintenta cuando vuelve la red.
- Si la subida falla, el egreso queda guardado sin imagen y se avisa con opción de reintentar.
- Al borrar el egreso o quitar la imagen, se borra también el archivo de Storage.

### Detalle

Todos los datos, con la imagen ampliable al tocarla. Acciones **Editar** (incluye cambiar o quitar la imagen) y **Borrar** (con confirmación).

---

## 4. Solapa Resumen

### Período principal

Por defecto, el **mes en curso**. Se puede elegir otro mes, una semana, un rango de días o global.

### Comparar con

- **Período anterior** (por defecto): mes con el mes anterior, semana con la semana anterior, rango de N días con los N días previos.
- **Elegir a mano:** un período del mismo tipo que el principal. Si el principal es un mes, cualquier otro mes; si es una semana, cualquier otra semana; si es un rango, cualquier otro rango (puede tener otro largo).
- **Sin comparación.**
- Con el período global no hay comparación.

### Contenido

1. **Tarjetas** de Ingresos, Egresos y Balance, con la variación contra el período comparado (`+12 %`). Si en el período comparado el valor era 0, se muestra "sin datos previos".
2. **Gráfico por categoría:** selector **Torta / Barras** y selector **Egresos / Ingresos**. Cada categoría con su color. Si el total es 0, se muestra un estado vacío en lugar del gráfico.
3. **Tabla por categoría:** monto, porcentaje del total, monto en el período comparado y diferencia.
4. **Gastos por medio de pago:** efectivo vs. transferencia, y desglose de transferencias por billetera.
5. Botón **Exportar a Excel**.

---

## 5. Exportación a Excel

Genera un `.xlsx` con lo que se está viendo en el Resumen:

- **Hoja "Movimientos":** fecha, hora, tipo, categoría, descripción, monto (celda numérica con formato de moneda), medio de pago, billetera, destinatario y si tiene comprobante.
- **Hoja "Resumen":** totales, balance, tabla por categoría y gastos por medio de pago.
- **Hoja "Comparación":** solo si hay un período comparado.

El archivo se comparte con la hoja de compartir del sistema (guardar en archivos, WhatsApp, mail). Nombre: `finanzas_<período>.xlsx`.

---

## 6. Datos y seguridad

### Firestore

```
users/{uid}/finance_categories/{categoryId}
  name: string           // 1–40
  nameKey: string        // nombre normalizado (minúsculas, sin tildes) para evitar duplicados
  type: "income" | "expense"
  colorValue: int
  createdAt: timestamp

users/{uid}/finance_wallets/{walletId}
  name: string           // 1–30
  nameKey: string
  createdAt: timestamp

users/{uid}/finance_movements/{movementId}
  type: "income" | "expense"
  amountCents: int       // 1 – 99999999999
  categoryId: string
  description: string    // 1–120
  occurredAt: timestamp
  createdAt: timestamp
  updatedAt: timestamp
  // solo egresos:
  paymentMethod: "cash" | "transfer"
  walletId: string | null      // obligatorio si paymentMethod == "transfer"
  recipient: string | null     // hasta 60
  receiptPath: string | null   // ruta en Storage
```

- La app escucha todos los movimientos del usuario ordenados por `occurredAt` (índice simple, sin índice compuesto) y filtra los períodos en el dispositivo. Así cualquier período o comparación se calcula al instante, también sin conexión.
- Los períodos se resuelven con los límites del día en la hora local del dispositivo.

### Reglas de Firestore

- Lectura y escritura en `users/{uid}/finance_*` solo si `request.auth.uid == uid`.
- Validación en create/update:
  - `type` ∈ {income, expense}.
  - `amountCents` entero entre 1 y 99999999999.
  - Largos de texto de esta especificación.
  - `occurredAt` es un timestamp no posterior a `request.time` (con margen de unos minutos).
  - Egresos: `paymentMethod` válido; `walletId` no nulo si es transferencia y nulo si es efectivo.
  - Ingresos: sin campos de egreso.
  - Sin campos extra.

### Reglas de Storage

- `users/{uid}/finance_receipts/{file}`: lectura y escritura solo para el dueño; solo `image/jpeg` o `image/png`; hasta 5 MB.

---

## 7. Guardado instantáneo (mismo enfoque que La Loba)

- La UI se actualiza al toque y la escritura a Firestore sigue en segundo plano.
- La persistencia offline de Firestore guarda la escritura en el dispositivo y la sincroniza cuando vuelve la red.
- Listas, configuración y resumen se alimentan de streams en tiempo real, así que lo local y lo sincronizado concilian solos.
- Si una escritura es rechazada, se muestra un aviso con opción de reintentar.

---

## 8. Arquitectura

- `frontend/lib/features/finanzas/` con `domain/`, `data/` y `presentation/`.
- BLoC / Cubit, `get_it` (`finanzas_di.dart`), ruta protegida por la política de acceso existente y acceso desde el dashboard.

### Dominio

- **Entidades:** `FinanceCategory`, `FinanceWallet`, `FinanceMovement`, `FinancePeriod` (`month`, `week`, `range`, `global`), `FinanceSummary`.
- **Servicios puros (sin Flutter ni Firebase):**
  - `MoneyFormat`: parseo de la entrada a centavos y formato `$ 1.234,56`.
  - `FinancePeriods`: límites de cada período (semana de lunes a domingo) y período anterior.
  - `FinanceSummaryCalculator`: totales, balance, desglose por categoría y por medio de pago, porcentajes y variaciones.
  - `NameKey`: normalización de nombres para detectar duplicados.
- **Repositorios:** `FinanceCategoryRepository`, `FinanceWalletRepository`, `FinanceMovementRepository`, `FinanceReceiptRepository`.

### Presentación

- `FinanzasWrapper` con `BottomNavigationBar`: Ingresos, Egresos, Resumen.
- Pantallas: lista de movimientos (compartida por tipo), formulario de movimiento, detalle de movimiento, configuración (tres pestañas) y resumen.

### Dependencias nuevas

- `fl_chart`: gráficos de torta y barras.
- `excel`: generación del `.xlsx`.
- `share_plus` + `path_provider`: guardar y compartir el archivo.
- `image_picker` ya está en el proyecto. Para comprimir se usa su `maxWidth` / `imageQuality`.

---

## 9. Testing

- **Dominio:** parseo y formato de montos (miles, coma, dos decimales, límites, rechazo de negativos), límites de períodos, período anterior, comparación manual, totales exactos en centavos, porcentajes, variaciones con base 0, "Sin categoría" y "Billetera eliminada".
- **Datos:** data sources contra `fake_cloud_firestore` (mapeo, consultas por rango de `occurredAt`, aislamiento por usuario).
- **BLoCs (`bloc_test`):** alta optimista, error de guardado, cambio de período, cambio de comparación, recálculo del resumen, subida de comprobante.
- **Widgets:**
  - Formulario: máscara de monto, checkbox de fecha actual, billetera obligatoria solo con transferencia, nueva categoría o billetera en línea.
  - Listas con filtro, detalle con editar y borrar, configuración y resumen con alternancia torta/barras.
- **Reglas:** un usuario no puede leer ni escribir datos de otro, y se rechazan montos inválidos, fechas futuras, transferencias sin billetera, campos extra e imágenes no permitidas.

---

## 10. Fuera de alcance

- Monedas distintas del peso argentino.
- Gastos fijos o recurrentes automáticos (se cargan a mano con su propia categoría).
- Presupuestos o límites por categoría.
- Medio de pago o billetera en los ingresos.
- Compartir finanzas entre usuarios.

## 11. Plan de entrega

1. Dominio: entidades, servicios puros (montos, períodos, resumen) y contratos, con tests.
2. Datos: modelos, data sources, repositorios, reglas de Firestore y Storage con sus tests.
3. Configuración: categorías y billeteras.
4. Ingresos y Egresos: listas con filtro, formulario, detalle y comprobante.
5. Resumen: tarjetas, comparación, gráficos, tabla y medios de pago.
6. Exportación a Excel.
7. Release `v1.5.0` con APK.
