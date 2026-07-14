USE master;
GO

IF DB_ID('TiendaDB') IS NOT NULL
BEGIN
    ALTER DATABASE TiendaDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE TiendaDB;
END
GO

CREATE DATABASE TiendaDB;
GO

USE TiendaDB;
GO


CREATE TABLE Cliente
(
    ClienteID  INT IDENTITY(1,1) PRIMARY KEY,
    Nombre     VARCHAR(60)  NOT NULL,
    Apellido   VARCHAR(60)  NOT NULL,
    DNI        CHAR(8)      NOT NULL UNIQUE,
    Email      VARCHAR(100) NULL,
    Ciudad     VARCHAR(50)  NOT NULL
);
GO

CREATE TABLE Producto
(
    ProductoID INT IDENTITY(1,1) PRIMARY KEY,
    Nombre     VARCHAR(80)   NOT NULL,
    Categoria  VARCHAR(40)   NOT NULL,
    Precio     DECIMAL(10,2) NOT NULL,
    Stock      INT           NOT NULL DEFAULT 0,
    CONSTRAINT CK_Precio CHECK (Precio > 0),
    CONSTRAINT CK_Stock  CHECK (Stock >= 0)
);
GO

CREATE TABLE Venta
(
    VentaID    INT IDENTITY(1,1) PRIMARY KEY,
    ClienteID  INT      NOT NULL,
    Fecha      DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT FK_Venta_Cliente FOREIGN KEY (ClienteID)
        REFERENCES Cliente(ClienteID)
);
GO

CREATE TABLE DetalleVenta
(
    VentaID    INT NOT NULL,
    ProductoID INT NOT NULL,
    Cantidad   INT           NOT NULL,
    Precio     DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_Detalle PRIMARY KEY (VentaID, ProductoID),
    CONSTRAINT FK_Detalle_Venta    FOREIGN KEY (VentaID)    REFERENCES Venta(VentaID),
    CONSTRAINT FK_Detalle_Producto FOREIGN KEY (ProductoID) REFERENCES Producto(ProductoID),
    CONSTRAINT CK_Cantidad CHECK (Cantidad > 0)
);
GO


INSERT INTO Cliente (Nombre, Apellido, DNI, Email, Ciudad) VALUES
 ('Ana',    'Torres',  '10000001', 'ana@correo.com',    'Lima'),
 ('Luis',   'Ramos',   '10000002', 'luis@correo.com',   'Arequipa'),
 ('Carla',  'Mendoza', '10000003', 'carla@correo.com',  'Lima'),
 ('Jorge',  'Quispe',  '10000004', 'jorge@correo.com',  'Trujillo'),
 ('Rosa',   'Flores',  '10000005', NULL,                'Lima');
GO

INSERT INTO Producto (Nombre, Categoria, Precio, Stock) VALUES
 ('Laptop HP 15',      'Computo',     2500.00, 10),
 ('Mouse Logitech',    'Accesorios',    45.00, 100),
 ('Teclado mecanico',  'Accesorios',   180.00, 50),
 ('Monitor 24"',       'Computo',      699.00, 20),
 ('Audifonos Sony',    'Audio',        250.00, 30),
 ('Cable HDMI',        'Accesorios',    25.00, 200);
GO

INSERT INTO Venta (ClienteID, Fecha) VALUES
 (1, '2026-06-10'),
 (1, '2026-06-25'),
 (2, '2026-07-01'),
 (3, '2026-07-05'),
 (4, '2026-07-10');
GO

INSERT INTO DetalleVenta (VentaID, ProductoID, Cantidad, Precio) VALUES
 (1, 1, 1, 2500.00),
 (1, 2, 2,   45.00),
 (2, 4, 1,  699.00),
 (3, 3, 1,  180.00),
 (3, 2, 1,   45.00),
 (4, 5, 2,  250.00),
 (5, 1, 1, 2500.00),
 (5, 6, 3,   25.00);
GO


SELECT
    c.Nombre + ' ' + c.Apellido AS Cliente,
    v.VentaID,
    v.Fecha,
    p.Nombre                    AS Producto,
    d.Cantidad,
    d.Precio,
    d.Cantidad * d.Precio       AS Subtotal
FROM Venta AS v
JOIN Cliente      AS c ON c.ClienteID  = v.ClienteID
JOIN DetalleVenta AS d ON d.VentaID    = v.VentaID
JOIN Producto     AS p ON p.ProductoID = d.ProductoID
ORDER BY v.VentaID;
GO


SELECT
    v.VentaID,
    c.Nombre + ' ' + c.Apellido    AS Cliente,
    COUNT(*)                       AS Productos,
    SUM(d.Cantidad * d.Precio)     AS Total
FROM Venta AS v
JOIN Cliente      AS c ON c.ClienteID = v.ClienteID
JOIN DetalleVenta AS d ON d.VentaID   = v.VentaID
GROUP BY v.VentaID, c.Nombre, c.Apellido
ORDER BY Total DESC;
GO


SELECT c.ClienteID, c.Nombre, c.Apellido, c.Ciudad
FROM Cliente AS c
LEFT JOIN Venta AS v ON v.ClienteID = c.ClienteID
WHERE v.VentaID IS NULL;
GO


SELECT
    p.Nombre,
    p.Categoria,
    SUM(d.Cantidad)                AS UnidadesVendidas,
    SUM(d.Cantidad * d.Precio)     AS TotalFacturado
FROM DetalleVenta AS d
JOIN Producto AS p ON p.ProductoID = d.ProductoID
GROUP BY p.Nombre, p.Categoria
HAVING SUM(d.Cantidad) >= 2
ORDER BY UnidadesVendidas DESC;
GO


SELECT
    c.Ciudad,
    COUNT(DISTINCT v.VentaID)  AS NroVentas,
    SUM(d.Cantidad * d.Precio) AS TotalVendido
FROM Cliente AS c
JOIN Venta        AS v ON v.ClienteID = c.ClienteID
JOIN DetalleVenta AS d ON d.VentaID   = v.VentaID
GROUP BY c.Ciudad
ORDER BY TotalVendido DESC;
GO


CREATE INDEX IX_Venta_Cliente ON Venta(ClienteID);
GO

SELECT * FROM Venta WHERE ClienteID = 1;
GO


CREATE VIEW vw_ResumenVentas
AS
SELECT
    v.VentaID,
    v.Fecha,
    c.Nombre + ' ' + c.Apellido AS Cliente,
    c.Ciudad,
    SUM(d.Cantidad * d.Precio)  AS Total
FROM Venta AS v
JOIN Cliente      AS c ON c.ClienteID = v.ClienteID
JOIN DetalleVenta AS d ON d.VentaID   = v.VentaID
GROUP BY v.VentaID, v.Fecha, c.Nombre, c.Apellido, c.Ciudad;
GO

SELECT * FROM vw_ResumenVentas ORDER BY Total DESC;
GO


CREATE PROCEDURE sp_RegistrarVenta
    @ClienteID  INT,
    @ProductoID INT,
    @Cantidad   INT
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM Cliente WHERE ClienteID = @ClienteID)
            THROW 50001, 'El cliente no existe.', 1;

        IF NOT EXISTS (SELECT 1 FROM Producto WHERE ProductoID = @ProductoID)
            THROW 50002, 'El producto no existe.', 1;

        IF (SELECT Stock FROM Producto WHERE ProductoID = @ProductoID) < @Cantidad
            THROW 50003, 'No hay stock suficiente.', 1;

        BEGIN TRANSACTION;

            DECLARE @Precio DECIMAL(10,2);
            SELECT @Precio = Precio FROM Producto WHERE ProductoID = @ProductoID;

            INSERT INTO Venta (ClienteID) VALUES (@ClienteID);

            DECLARE @VentaID INT = SCOPE_IDENTITY();

            INSERT INTO DetalleVenta (VentaID, ProductoID, Cantidad, Precio)
            VALUES (@VentaID, @ProductoID, @Cantidad, @Precio);

            UPDATE Producto
               SET Stock = Stock - @Cantidad
             WHERE ProductoID = @ProductoID;

        COMMIT TRANSACTION;

        SELECT @VentaID AS VentaCreada, 'Venta registrada OK' AS Mensaje;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        SELECT ERROR_NUMBER() AS Error, ERROR_MESSAGE() AS Mensaje;
    END CATCH
END
GO

EXEC sp_RegistrarVenta @ClienteID = 5, @ProductoID = 2, @Cantidad = 3;
GO

EXEC sp_RegistrarVenta @ClienteID = 1, @ProductoID = 1, @Cantidad = 9999;
GO

SELECT ProductoID, Nombre, Stock FROM Producto WHERE ProductoID IN (1, 2);
GO


CREATE TABLE AuditoriaPrecio
(
    AuditoriaID    INT IDENTITY(1,1) PRIMARY KEY,
    ProductoID     INT           NOT NULL,
    PrecioAnterior DECIMAL(10,2) NOT NULL,
    PrecioNuevo    DECIMAL(10,2) NOT NULL,
    Usuario        VARCHAR(100)  NOT NULL DEFAULT SUSER_SNAME(),
    Fecha          DATETIME      NOT NULL DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_AuditarPrecio
ON Producto
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO AuditoriaPrecio (ProductoID, PrecioAnterior, PrecioNuevo)
    SELECT
        i.ProductoID,
        d.Precio,
        i.Precio
    FROM inserted AS i
    JOIN deleted  AS d ON d.ProductoID = i.ProductoID
    WHERE i.Precio <> d.Precio;
END
GO

UPDATE Producto SET Precio = Precio * 1.10 WHERE Categoria = 'Accesorios';
GO

SELECT * FROM AuditoriaPrecio;
GO


USE master;
GO
IF SUSER_ID('usuario_reportes') IS NOT NULL DROP LOGIN usuario_reportes;
GO
CREATE LOGIN usuario_reportes WITH PASSWORD = 'Clave$egura2026';
GO

USE TiendaDB;
GO
CREATE USER usuario_reportes FOR LOGIN usuario_reportes;
GO

CREATE ROLE rol_solo_lectura;
GO

GRANT SELECT ON vw_ResumenVentas TO rol_solo_lectura;
DENY  SELECT ON Cliente          TO rol_solo_lectura;
GO

ALTER ROLE rol_solo_lectura ADD MEMBER usuario_reportes;
GO

EXECUTE AS USER = 'usuario_reportes';
    SELECT * FROM vw_ResumenVentas;
REVERT;
GO


DECLARE @archivo NVARCHAR(400) =
    'C:\Backup\TiendaDB_FULL_' + FORMAT(GETDATE(), 'yyyyMMdd_HHmmss') + '.bak';

BACKUP DATABASE TiendaDB
TO DISK = @archivo
WITH INIT, STATS = 10;
GO

SELECT
    database_name             AS BaseDatos,
    CASE type WHEN 'D' THEN 'FULL'
              WHEN 'I' THEN 'DIFERENCIAL'
              WHEN 'L' THEN 'LOG' END AS Tipo,
    backup_finish_date        AS Fecha
FROM msdb.dbo.backupset
WHERE database_name = 'TiendaDB'
ORDER BY backup_finish_date DESC;
GO


SELECT
    bs.database_name              AS BaseDatos,
    CASE bs.type WHEN 'D' THEN 'FULL'
                 WHEN 'I' THEN 'DIFERENCIAL'
                 WHEN 'L' THEN 'LOG' END  AS Tipo,
    bs.backup_finish_date         AS Fecha,
    CAST(bs.backup_size / 1048576.0 AS DECIMAL(10,2)) AS TamanoMB,
    bmf.physical_device_name      AS RutaDelArchivo
FROM msdb.dbo.backupset AS bs
JOIN msdb.dbo.backupmediafamily AS bmf
     ON bmf.media_set_id = bs.media_set_id
WHERE bs.database_name = 'TiendaDB'
ORDER BY bs.backup_finish_date DESC;