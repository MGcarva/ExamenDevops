CREATE TABLE IF NOT EXISTS productos (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(120) NOT NULL,
  descripcion VARCHAR(255),
  precio DECIMAL(10,2) NOT NULL,
  stock INT NOT NULL DEFAULT 0,
  creado_en TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO productos (nombre, descripcion, precio, stock) VALUES
  ('Teclado mecanico', 'Switches rojos, retroiluminado', 34990.00, 25),
  ('Mouse inalambrico', 'Sensor optico 1600 DPI', 12990.00, 40),
  ('Monitor 24 pulgadas', 'Full HD, 75Hz', 129990.00, 12);
