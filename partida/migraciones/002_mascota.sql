-- Creación de la tabla mascotas
CREATE TABLE mascotas (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    especie VARCHAR(50) NOT NULL,
    raza VARCHAR(100) NOT NULL,
    edad INTEGER NOT NULL CHECK (edad >= 0),
    propietario VARCHAR(100) NOT NULL,
    fecha_registro TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Inserción de datos sintéticos
INSERT INTO mascotas (nombre, especie, raza, edad, propietario)
VALUES
    ('Max', 'Perro', 'Labrador', 4, 'Carlos Pérez'),
    ('Luna', 'Gato', 'Siamés', 2, 'María Rodríguez'),
    ('Rocky', 'Perro', 'Pastor Alemán', 5, 'Juan Martínez'),
    ('Nina', 'Conejo', 'Mini Lop', 1, 'Laura Gómez'),
    ('Simba', 'Gato', 'Persa', 3, 'Andrés Torres');