-- Arquivo: ecommerce_logical_model_fixed.sql
-- Esquema lógico para cenário de E-COMMERCE (versão corrigida)

-- 1) Criação do schema
CREATE SCHEMA IF NOT EXISTS ecommerce;
USE ecommerce;

-- 2) Tabelas principais

-- Clientes (Pessoa Física ou Jurídica)
CREATE TABLE customers (
  customer_id INT AUTO_INCREMENT PRIMARY KEY,
  account_type ENUM('PF','PJ') NOT NULL,
  name VARCHAR(200) NOT NULL,
  email VARCHAR(150) UNIQUE,
  phone VARCHAR(40),
  cpf VARCHAR(14) DEFAULT NULL,
  cnpj VARCHAR(20) DEFAULT NULL,
  birth_date DATE DEFAULT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CHECK (
    (account_type='PF' AND cpf IS NOT NULL AND cnpj IS NULL)
    OR
    (account_type='PJ' AND cnpj IS NOT NULL AND cpf IS NULL)
  )
);

-- Endereços (um cliente pode ter vários endereços)
CREATE TABLE addresses (
  address_id INT AUTO_INCREMENT PRIMARY KEY,
  customer_id INT NOT NULL,
  label VARCHAR(50), -- ex: 'Entrega', 'Cobrança'
  street VARCHAR(200) NOT NULL,
  number VARCHAR(30),
  complement VARCHAR(100),
  district VARCHAR(100),
  city VARCHAR(100) NOT NULL,
  state VARCHAR(50) NOT NULL,
  zip VARCHAR(20),
  country VARCHAR(80) DEFAULT 'BR',
  is_billing BOOLEAN DEFAULT FALSE,
  FOREIGN KEY (customer_id) REFERENCES customers(customer_id) ON DELETE CASCADE
);

-- Fornecedores
CREATE TABLE suppliers (
  supplier_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(200) NOT NULL,
  contact_email VARCHAR(150),
  phone VARCHAR(40)
);

-- Vendedores (podem ser marketplace sellers ou internos)
CREATE TABLE vendors (
  vendor_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(200) NOT NULL,
  contact_email VARCHAR(150),
  phone VARCHAR(40)
);

-- Relação opcional que indica se um vendedor é também fornecedor
CREATE TABLE vendor_supplier (
  vendor_id INT NOT NULL,
  supplier_id INT NOT NULL,
  PRIMARY KEY (vendor_id, supplier_id),
  FOREIGN KEY (vendor_id) REFERENCES vendors(vendor_id) ON DELETE CASCADE,
  FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id) ON DELETE CASCADE
);

-- Produtos
CREATE TABLE products (
  product_id INT AUTO_INCREMENT PRIMARY KEY,
  supplier_id INT NOT NULL,
  sku VARCHAR(60) UNIQUE,
  name VARCHAR(200) NOT NULL,
  description TEXT,
  price DECIMAL(12,2) NOT NULL CHECK (price >= 0),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id)
);

-- Estoque / Inventário
CREATE TABLE inventories (
  inventory_id INT AUTO_INCREMENT PRIMARY KEY,
  product_id INT NOT NULL,
  quantity INT NOT NULL DEFAULT 0 CHECK (quantity >= 0),
  warehouse VARCHAR(100),
  last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE
);

-- Pagamentos (formas cadastradas pelo cliente). Um cliente pode ter várias formas.
CREATE TABLE payment_methods (
  payment_method_id INT AUTO_INCREMENT PRIMARY KEY,
  customer_id INT NOT NULL,
  method_type ENUM('CARD','BOLETO','PIX','TRANSFER') NOT NULL,
  provider VARCHAR(100),
  details JSON DEFAULT NULL,
  is_default BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (customer_id) REFERENCES customers(customer_id) ON DELETE CASCADE
);

-- Pedidos
CREATE TABLE orders (
  order_id INT AUTO_INCREMENT PRIMARY KEY,
  customer_id INT NOT NULL,
  vendor_id INT DEFAULT NULL,
  order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  status ENUM('CREATED','PAID','PROCESSING','SHIPPED','DELIVERED','CANCELLED') DEFAULT 'CREATED',
  total DECIMAL(12,2) DEFAULT 0 CHECK (total >= 0),
  FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
  FOREIGN KEY (vendor_id) REFERENCES vendors(vendor_id)
);

-- Itens do pedido
CREATE TABLE order_items (
  order_item_id INT AUTO_INCREMENT PRIMARY KEY,
  order_id INT NOT NULL,
  product_id INT NOT NULL,
  quantity INT NOT NULL CHECK (quantity > 0),
  unit_price DECIMAL(12,2) NOT NULL CHECK (unit_price >= 0),
  FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
  FOREIGN KEY (product_id) REFERENCES products(product_id)
);

-- Entrega (um pedido possui 0..1 entrega; delivery.order_id único)
CREATE TABLE deliveries (
  delivery_id INT AUTO_INCREMENT PRIMARY KEY,
  order_id INT NOT NULL UNIQUE,
  status ENUM('PENDING','SHIPPED','IN_TRANSIT','OUT_FOR_DELIVERY','DELIVERED','RETURNED') DEFAULT 'PENDING',
  tracking_code VARCHAR(120) DEFAULT NULL,
  ship_date TIMESTAMP NULL,
  delivered_date TIMESTAMP NULL,
  FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE
);

-- Pagamentos realizados por pedido (um pedido pode ter várias transações)
CREATE TABLE payments (
  payment_id INT AUTO_INCREMENT PRIMARY KEY,
  order_id INT NOT NULL,
  payment_method_id INT NULL,
  amount DECIMAL(12,2) NOT NULL CHECK (amount >= 0),
  paid_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  gateway_transaction_id VARCHAR(200),
  FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
  FOREIGN KEY (payment_method_id) REFERENCES payment_methods(payment_method_id)
);

-- Índices úteis
CREATE INDEX idx_products_supplier ON products(supplier_id);
CREATE INDEX idx_orders_customer ON orders(customer_id);
CREATE INDEX idx_orders_date ON orders(order_date);

-- 3) Persistência de dados (dados de exemplo para testes)

-- Suppliers
INSERT INTO suppliers (name, contact_email, phone) VALUES
('ACME Supplies Ltda', 'contato@acme.com', '+55 11 9999-0001'),
('Bela Fornecedora SA', 'vendas@bela.com', '+55 21 9999-0002');

-- Vendors
INSERT INTO vendors (name, contact_email, phone) VALUES
('Loja Razao Social', 'comercial@lojarazao.com', '+55 11 9888-0001'),
('Marketplace X', 'suporte@marketx.com', '+55 11 9888-0002');

-- Indica que Marketplace X também é fornecedor (exemplo)
INSERT INTO vendor_supplier (vendor_id, supplier_id) VALUES (2, 2);

-- Customers (PF e PJ)
-- >>> ATENÇÃO: aqui foi corrigida a lista de colunas para incluir 'cnpj' (necessário para PJ)
INSERT INTO customers (account_type, name, email, phone, cpf, cnpj, birth_date) VALUES
('PF','Maria Oliveira','maria.oliveira@mail.com','+55 11 97777-0001','123.456.789-09',NULL,'1985-06-15'),
('PF','Joao Silva','joao.silva@mail.com','+55 11 97777-0002','987.654.321-00',NULL,'1992-12-02'),
('PJ','Studio CNPJ Ltda','contato@studiocnpj.com','+55 21 97777-0003',NULL,'12.345.678/0001-90','2000-01-01');

-- Addresses
INSERT INTO addresses (customer_id,label,street,number,city,state,zip,country,is_billing) VALUES
(1,'Entrega','Rua das Flores','100','Sao Paulo','SP','01000-000','BR',FALSE),
(1,'Cobranca','Av. Central','200','Sao Paulo','SP','01001-000','BR',TRUE),
(2,'Entrega','Rua das Acacias','45','Sao Paulo','SP','01002-000','BR',FALSE),
(3,'Entrega','Av. Empresarial','900','Rio de Janeiro','RJ','20000-000','BR',TRUE);

-- Products
INSERT INTO products (supplier_id,sku,name,description,price) VALUES
(1,'ACM-001','Cafeteira ACME 1500','Cafeteira elétrica 1.5L',249.90),
(1,'ACM-002','Xícara ACME','Conjunto de 6 xícaras',79.50),
(2,'BEL-100','Mesa Bela 120x60','Mesa de madeira maciça',599.00);

-- Inventory
INSERT INTO inventories (product_id,quantity,warehouse) VALUES
(1,20,'SP-WH1'),
(2,100,'SP-WH1'),
(3,5,'RJ-WH2');

-- Payment methods (clientes podem ter varias)
INSERT INTO payment_methods (customer_id,method_type,provider,details,is_default) VALUES
(1,'CARD','Visa',JSON_OBJECT('masked','**** **** **** 4242','expiry','12/2026'),TRUE),
(2,'PIX','Banco X',JSON_OBJECT('pix_key','joao@pix'),TRUE),
(3,'TRANSFER','Banco Y',JSON_OBJECT('agency','1234','account','56789'),TRUE);

-- Orders e order_items
INSERT INTO orders (customer_id,vendor_id,order_date,status,total) VALUES
(1,1,'2025-11-01 10:00:00','PAID',329.40),
(2,2,'2025-11-10 15:30:00','SHIPPED',149.90),
(1,2,'2025-11-15 09:20:00','CREATED',599.00);

INSERT INTO order_items (order_id,product_id,quantity,unit_price) VALUES
(1,1,1,249.90),
(1,2,1,79.50),
(2,2,2,74.95),
(3,3,1,599.00);

-- Deliveries
INSERT INTO deliveries (order_id,status,tracking_code,ship_date) VALUES
(1,'DELIVERED','BRACME123456','2025-11-03 14:00:00'),
(2,'SHIPPED','BRMARKETX654321','2025-11-12 09:00:00');

-- Payments (transações)
INSERT INTO payments (order_id,payment_method_id,amount,gateway_transaction_id,paid_at) VALUES
(1,1,329.40,'TXN-0001','2025-11-01 10:05:00'),
(2,2,149.90,'TXN-0002','2025-11-10 15:35:00');

-- Atualizar total de pedidos a partir dos itens (exemplo de uso local)
UPDATE orders o
SET o.total = (
  SELECT COALESCE(SUM(oi.quantity * oi.unit_price),0)
  FROM order_items oi
  WHERE oi.order_id = o.order_id
);

-- 4) Queries exemplo (resolvem os requisitos pedidos)
-- Pergunta: Quantos pedidos foram feitos por cada cliente?
SELECT c.customer_id, c.name, COUNT(o.order_id) AS total_pedidos
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.name
ORDER BY total_pedidos DESC;

-- Algum vendedor também é fornecedor?
SELECT v.vendor_id, v.name AS vendor_name, s.supplier_id, s.name AS supplier_name
FROM vendors v
JOIN vendor_supplier vs ON v.vendor_id = vs.vendor_id
JOIN suppliers s ON vs.supplier_id = s.supplier_id;

-- Produtos, fornecedores e estoques
SELECT p.product_id, p.sku, p.name AS product_name, s.name AS supplier_name,
       COALESCE(i.quantity,0) AS quantity_in_stock,
       (p.price * COALESCE(i.quantity,0)) AS total_value_in_stock
FROM products p
LEFT JOIN suppliers s ON p.supplier_id = s.supplier_id
LEFT JOIN inventories i ON p.product_id = i.product_id
ORDER BY total_value_in_stock DESC;

-- Nomes dos fornecedores e nomes dos produtos
SELECT s.name AS supplier_name, GROUP_CONCAT(p.name SEPARATOR '; ') AS products
FROM suppliers s
LEFT JOIN products p ON p.supplier_id = s.supplier_id
GROUP BY s.supplier_id, s.name;

-- Clientes que gastaram mais (HAVING)
SELECT c.customer_id, c.name, COUNT(o.order_id) AS orders_count,
       SUM(o.total) AS total_spent,
       AVG(o.total) AS avg_order_value
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.name
HAVING SUM(o.total) > 200
ORDER BY total_spent DESC;

-- Pedidos com status de entrega e código de rastreio
SELECT o.order_id, c.name AS customer_name, o.order_date, o.total, d.status AS delivery_status, d.tracking_code
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
LEFT JOIN deliveries d ON o.order_id = d.order_id
ORDER BY o.order_date DESC;

-- Estoque baixo
SELECT p.product_id, p.name, COALESCE(i.quantity,0) AS qty
FROM products p
LEFT JOIN inventories i ON p.product_id = i.product_id
WHERE COALESCE(i.quantity,0) < 10
ORDER BY qty ASC;

-- Orders detalhados com subtotal por item
SELECT o.order_id, c.name AS customer_name, p.name AS product_name, oi.quantity, oi.unit_price,
       (oi.quantity * oi.unit_price) AS line_subtotal
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
JOIN products p ON oi.product_id = p.product_id
ORDER BY o.order_id, line_subtotal DESC;

-- Vendedores que são fornecedores — listagem com contagem de produtos fornecidos
SELECT v.vendor_id, v.name AS vendor_name, COUNT(p.product_id) AS products_provided
FROM vendors v
JOIN vendor_supplier vs ON v.vendor_id = vs.vendor_id
JOIN suppliers s ON vs.supplier_id = s.supplier_id
JOIN products p ON p.supplier_id = s.supplier_id
GROUP BY v.vendor_id, v.name
HAVING COUNT(p.product_id) > 0;

-- Top 5 produtos mais vendidos
SELECT p.product_id, p.name, SUM(oi.quantity) AS total_sold
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
GROUP BY p.product_id, p.name
ORDER BY total_sold DESC
LIMIT 5;
