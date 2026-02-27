-- Base de datos PinguinoApp v2
-- Autor Kevin Denilson Cax Coc

-- ============================
-- TABLAS PRINCIPALES
-- ============================

CREATE TABLE categorias_gastos (
    categoria_gasto_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre_categoria VARCHAR(150) NOT NULL
);

CREATE TABLE vehiculos (
    vehiculo_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    placa VARCHAR(20) NOT NULL UNIQUE,
    descripcion VARCHAR(255),
    marca VARCHAR(100),
    modelo VARCHAR(100),
    anio INTEGER,
    color VARCHAR(50),
    kilometraje DOUBLE PRECISION,
    estado VARCHAR(50) NOT NULL DEFAULT 'ACTIVO'
);

CREATE TABLE empleados (
    empleado_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    apellido VARCHAR(150) NOT NULL,
    fecha_contratacion DATE,
    porcentaje_comision NUMERIC(5,2) NOT NULL,
    vehiculo_id BIGINT,
    CONSTRAINT fk_empleado_vehiculo
        FOREIGN KEY (vehiculo_id)
        REFERENCES vehiculos(vehiculo_id)
);

CREATE TABLE roles (
    rol_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre_rol VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE usuarios (
    usuario_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    empleado_id BIGINT UNIQUE,
    nombre_usuario VARCHAR(100) NOT NULL UNIQUE,
    contrasenia VARCHAR(255) NOT NULL,
    rol_id BIGINT,
    CONSTRAINT fk_usuario_empleado
        FOREIGN KEY (empleado_id)
        REFERENCES empleados(empleado_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_usuario_rol
        FOREIGN KEY (rol_id)
        REFERENCES roles(rol_id)
);

CREATE TABLE inventario_productos (
    producto_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre_producto VARCHAR(200) NOT NULL,
    tipo_producto VARCHAR(100) NOT NULL,
    precio_unitario NUMERIC(12,2) NOT NULL,
    existencia INTEGER NOT NULL DEFAULT 0,
    stock_minimo INTEGER NOT NULL DEFAULT 10
);

CREATE TABLE ventas (
    venta_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    empleado_id BIGINT,
    fecha_venta DATE NOT NULL,
    total_venta_dia NUMERIC(14,2) NOT NULL,
    porcentaje_comision_aplicado NUMERIC(5,2),
    CONSTRAINT fk_venta_empleado
        FOREIGN KEY (empleado_id)
        REFERENCES empleados(empleado_id)
);

CREATE TABLE detalle_ventas (
    detalle_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    venta_id BIGINT NOT NULL,
    producto_id BIGINT NOT NULL,
    cantidad INTEGER NOT NULL,
    subtotal NUMERIC(14,2) NOT NULL,
    CONSTRAINT fk_detalle_venta
        FOREIGN KEY (venta_id)
        REFERENCES ventas(venta_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_detalle_producto
        FOREIGN KEY (producto_id)
        REFERENCES inventario_productos(producto_id)
);

CREATE TABLE movimientos_inventario (
    movimiento_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    producto_id BIGINT NOT NULL,
    tipo_movimiento VARCHAR(50) NOT NULL,
    cantidad INTEGER NOT NULL,
    fecha_movimiento TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    venta_id BIGINT,
    usuario_id BIGINT,
    observacion VARCHAR(255),
    existencia_anterior INTEGER NOT NULL,
    existencia_nueva INTEGER NOT NULL,
    CONSTRAINT fk_mov_producto
        FOREIGN KEY (producto_id)
        REFERENCES inventario_productos(producto_id),
    CONSTRAINT fk_mov_venta
        FOREIGN KEY (venta_id)
        REFERENCES ventas(venta_id),
    CONSTRAINT fk_mov_usuario
        FOREIGN KEY (usuario_id)
        REFERENCES usuarios(usuario_id)
);

CREATE TABLE gastos (
    gasto_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    fecha_gasto DATE NOT NULL,
    descripcion_gasto VARCHAR(255),
    categoria_gasto_id BIGINT,
    vehiculo_id BIGINT,
    tipo_gasto_vehiculo VARCHAR(50),
    monto NUMERIC(14,2),
    CONSTRAINT fk_gasto_categoria
        FOREIGN KEY (categoria_gasto_id)
        REFERENCES categorias_gastos(categoria_gasto_id),
    CONSTRAINT fk_gasto_vehiculo
        FOREIGN KEY (vehiculo_id)
        REFERENCES vehiculos(vehiculo_id)
);

-- ============================
-- ÍNDICES IMPORTANTES
-- ============================

CREATE INDEX idx_ventas_fecha ON ventas(fecha_venta);
CREATE INDEX idx_ventas_empleado ON ventas(empleado_id);
CREATE INDEX idx_detalle_venta ON detalle_ventas(venta_id);
CREATE INDEX idx_movimientos_producto ON movimientos_inventario(producto_id);


-- ============================
-- Bitacora
-- ============================

CREATE TABLE IF NOT EXISTS bitacora (
    bitacora_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    tabla_afectada VARCHAR(50) NOT NULL,
    registro_afectado_id BIGINT NOT NULL,
    tipo_operacion VARCHAR(10) NOT NULL,
    descripcion_cambio TEXT,
    fecha_evento TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- ============================
-- Función Ventas
-- ============================

CREATE OR REPLACE FUNCTION fn_bitacora_ventas()
RETURNS TRIGGER AS $$
BEGIN

    IF TG_OP = 'INSERT' THEN
        INSERT INTO bitacora(tabla_afectada, registro_afectado_id, tipo_operacion, descripcion_cambio)
        VALUES ('ventas', NEW.venta_id, 'INSERT',
                'Nueva venta creada');
        RETURN NEW;
    END IF;

    IF TG_OP = 'UPDATE' THEN
        INSERT INTO bitacora(tabla_afectada, registro_afectado_id, tipo_operacion, descripcion_cambio)
        VALUES ('ventas', NEW.venta_id, 'UPDATE',
                'Venta actualizada');
        RETURN NEW;
    END IF;

    IF TG_OP = 'DELETE' THEN
        INSERT INTO bitacora(tabla_afectada, registro_afectado_id, tipo_operacion, descripcion_cambio)
        VALUES ('ventas', OLD.venta_id, 'DELETE',
                'Venta eliminada');
        RETURN OLD;
    END IF;

END;
$$ LANGUAGE plpgsql;


DROP TRIGGER IF EXISTS tr_bitacora_ventas ON ventas;


-- ============================
-- Trigger Ventas
-- ============================

CREATE TRIGGER tr_bitacora_ventas
AFTER INSERT OR UPDATE OR DELETE
ON ventas
FOR EACH ROW
EXECUTE FUNCTION fn_bitacora_ventas();



-- ============================
-- Función Detalle Ventas
-- ============================

CREATE OR REPLACE FUNCTION fn_bitacora_detalle_ventas()
RETURNS TRIGGER AS $$
BEGIN

    IF TG_OP = 'INSERT' THEN
        INSERT INTO bitacora(tabla_afectada, registro_afectado_id, tipo_operacion, descripcion_cambio)
        VALUES ('detalle_ventas', NEW.detalle_id, 'INSERT',
                'Producto agregado a venta');
        RETURN NEW;
    END IF;

    IF TG_OP = 'DELETE' THEN
        INSERT INTO bitacora(tabla_afectada, registro_afectado_id, tipo_operacion, descripcion_cambio)
        VALUES ('detalle_ventas', OLD.detalle_id, 'DELETE',
                'Producto eliminado de venta');
        RETURN OLD;
    END IF;

END;
$$ LANGUAGE plpgsql;


DROP TRIGGER IF EXISTS tr_bitacora_detalle_ventas ON detalle_ventas;

-- ============================
-- Trigger Detalle Ventas
-- ============================

CREATE TRIGGER tr_bitacora_detalle_ventas
AFTER INSERT OR DELETE
ON detalle_ventas
FOR EACH ROW
EXECUTE FUNCTION fn_bitacora_detalle_ventas();


-- ============================
-- Función Gastos
-- ============================

CREATE OR REPLACE FUNCTION fn_bitacora_gastos()
RETURNS TRIGGER AS $$
BEGIN

    IF TG_OP = 'INSERT' THEN
        INSERT INTO bitacora(tabla_afectada, registro_afectado_id, tipo_operacion, descripcion_cambio)
        VALUES ('gastos', NEW.gasto_id, 'INSERT',
                'Nuevo gasto registrado');
        RETURN NEW;
    END IF;

    IF TG_OP = 'UPDATE' THEN
        INSERT INTO bitacora(tabla_afectada, registro_afectado_id, tipo_operacion, descripcion_cambio)
        VALUES ('gastos', NEW.gasto_id, 'UPDATE',
                'Gasto actualizado');
        RETURN NEW;
    END IF;

    IF TG_OP = 'DELETE' THEN
        INSERT INTO bitacora(tabla_afectada, registro_afectado_id, tipo_operacion, descripcion_cambio)
        VALUES ('gastos', OLD.gasto_id, 'DELETE',
                'Gasto eliminado');
        RETURN OLD;
    END IF;

END;
$$ LANGUAGE plpgsql;


-- ============================
-- Trigger Gastos
-- ============================

DROP TRIGGER IF EXISTS tr_bitacora_gastos ON gastos;

CREATE TRIGGER tr_bitacora_gastos
AFTER INSERT OR UPDATE OR DELETE
ON gastos
FOR EACH ROW
EXECUTE FUNCTION fn_bitacora_gastos();