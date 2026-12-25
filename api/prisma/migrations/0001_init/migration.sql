-- Fitora initial schema (applied by Prisma Migrate)

CREATE EXTENSION IF NOT EXISTS pg_trgm;   -- fast partial-name search

CREATE TYPE user_role       AS ENUM ('customer','seller','admin');
CREATE TYPE user_status     AS ENUM ('active','disabled');
CREATE TYPE product_status  AS ENUM ('draft','active','archived');
CREATE TYPE order_status    AS ENUM ('pending','paid','processing','completed','cancelled');
CREATE TYPE payment_status  AS ENUM ('pending','succeeded','failed','refunded');
CREATE TYPE shipment_status AS ENUM ('pending','shipped','delivered','returned');

CREATE FUNCTION set_updated_at() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN NEW.updated_at = now(); RETURN NEW; END $$;

-- Users
CREATE TABLE users (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  email         text NOT NULL UNIQUE CHECK (email = lower(email)),
  password_hash text NOT NULL,            -- bcrypt/argon2 output only
  role          user_role   NOT NULL DEFAULT 'customer',
  status        user_status NOT NULL DEFAULT 'active',
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE user_profiles (
  user_id    bigint PRIMARY KEY REFERENCES users ON DELETE CASCADE,
  full_name  text NOT NULL,
  phone      text,
  avatar_url text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- Catalog
CREATE TABLE categories (
  id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  parent_id  bigint REFERENCES categories ON DELETE RESTRICT,
  name       text NOT NULL,
  slug       text NOT NULL UNIQUE,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE products (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  seller_id   bigint NOT NULL REFERENCES users ON DELETE RESTRICT,
  category_id bigint NOT NULL REFERENCES categories ON DELETE RESTRICT,
  name        text NOT NULL,
  slug        text NOT NULL UNIQUE,
  description text NOT NULL DEFAULT '',
  base_price  numeric(12,2) NOT NULL CHECK (base_price >= 0),
  status      product_status NOT NULL DEFAULT 'draft',
  is_featured boolean NOT NULL DEFAULT false,
  search      tsvector GENERATED ALWAYS AS
                (to_tsvector('english', name || ' ' || description)) STORED,
  created_at  timestamptz NOT NULL DEFAULT now(),
  updated_at  timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE product_variants (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  product_id     bigint NOT NULL REFERENCES products ON DELETE CASCADE,
  size           text NOT NULL,
  color          text NOT NULL,
  sku            text NOT NULL UNIQUE,
  price_override numeric(12,2) CHECK (price_override >= 0),
  stock_qty      integer NOT NULL DEFAULT 0 CHECK (stock_qty >= 0),
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now(),
  UNIQUE (product_id, size, color)
);
CREATE TABLE product_images (
  id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  product_id bigint NOT NULL REFERENCES products ON DELETE CASCADE,
  color      text NOT NULL DEFAULT '',
  url        text NOT NULL,
  position   integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE product_models (
  id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  product_id bigint NOT NULL REFERENCES products ON DELETE CASCADE,
  color      text NOT NULL DEFAULT '',     -- '' = all colors
  model_url  text NOT NULL,
  poster_url text,
  file_size  bigint CHECK (file_size > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (product_id, color)
);

-- Cart and wishlist
CREATE TABLE cart_items (
  user_id    bigint NOT NULL REFERENCES users ON DELETE CASCADE,
  variant_id bigint NOT NULL REFERENCES product_variants ON DELETE CASCADE,
  quantity   integer NOT NULL CHECK (quantity > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, variant_id)
);
CREATE TABLE wishlist_items (
  user_id    bigint NOT NULL REFERENCES users ON DELETE CASCADE,
  product_id bigint NOT NULL REFERENCES products ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, product_id)
);

-- Orders
CREATE TABLE orders (
  id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  customer_id     bigint NOT NULL REFERENCES users ON DELETE RESTRICT,
  status          order_status NOT NULL DEFAULT 'pending',
  subtotal        numeric(12,2) NOT NULL CHECK (subtotal >= 0),
  shipping_fee    numeric(12,2) NOT NULL DEFAULT 0 CHECK (shipping_fee >= 0),
  total           numeric(12,2) NOT NULL CHECK (total = subtotal + shipping_fee),
  currency        char(3) NOT NULL DEFAULT 'BDT',
  recipient_name  text NOT NULL,
  phone           text NOT NULL,
  address_line    text NOT NULL,
  city            text NOT NULL,
  postal_code     text,
  idempotency_key text NOT NULL,
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now(),
  UNIQUE (customer_id, idempotency_key)
);
CREATE TABLE order_items (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  order_id     bigint NOT NULL REFERENCES orders ON DELETE CASCADE,
  variant_id   bigint NOT NULL REFERENCES product_variants ON DELETE RESTRICT,
  seller_id    bigint NOT NULL REFERENCES users ON DELETE RESTRICT,
  product_name text NOT NULL,
  size         text NOT NULL,
  color        text NOT NULL,
  unit_price   numeric(12,2) NOT NULL CHECK (unit_price >= 0),
  quantity     integer NOT NULL CHECK (quantity > 0),
  created_at   timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE payments (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  order_id     bigint NOT NULL REFERENCES orders ON DELETE RESTRICT,
  provider     text NOT NULL,
  provider_ref text NOT NULL,
  amount       numeric(12,2) NOT NULL CHECK (amount >= 0),
  status       payment_status NOT NULL DEFAULT 'pending',
  created_at   timestamptz NOT NULL DEFAULT now(),
  updated_at   timestamptz NOT NULL DEFAULT now(),
  UNIQUE (provider, provider_ref)
);
CREATE TABLE shipments (
  id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  order_id        bigint NOT NULL REFERENCES orders ON DELETE CASCADE,
  seller_id       bigint NOT NULL REFERENCES users ON DELETE RESTRICT,
  status          shipment_status NOT NULL DEFAULT 'pending',
  carrier         text,
  tracking_number text,
  delivered_at    timestamptz,
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now(),
  UNIQUE (order_id, seller_id)
);

-- Reviews and messaging
CREATE TABLE reviews (
  id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id    bigint NOT NULL REFERENCES users ON DELETE RESTRICT,
  product_id bigint NOT NULL REFERENCES products ON DELETE RESTRICT,
  rating     smallint NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment    text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, product_id)
);
CREATE TABLE conversations (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  customer_id bigint NOT NULL REFERENCES users ON DELETE CASCADE,
  seller_id   bigint NOT NULL REFERENCES users ON DELETE CASCADE,
  created_at  timestamptz NOT NULL DEFAULT now(),
  UNIQUE (customer_id, seller_id),
  CHECK (customer_id <> seller_id)
);
CREATE TABLE messages (
  id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  conversation_id bigint NOT NULL REFERENCES conversations ON DELETE CASCADE,
  sender_id       bigint NOT NULL REFERENCES users ON DELETE CASCADE,
  body            text NOT NULL CHECK (length(body) BETWEEN 1 AND 4000),
  read_at         timestamptz,
  created_at      timestamptz NOT NULL DEFAULT now()
);

-- Recommendation data (logic lives in the service layer)
CREATE TABLE browsing_events (
  id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id    bigint NOT NULL REFERENCES users ON DELETE CASCADE,
  product_id bigint NOT NULL REFERENCES products ON DELETE CASCADE,
  event_type text NOT NULL CHECK (event_type IN ('view','search_click','cart_add')),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE user_preferences (
  user_id     bigint NOT NULL REFERENCES users ON DELETE CASCADE,
  category_id bigint NOT NULL REFERENCES categories ON DELETE CASCADE,
  weight      real NOT NULL DEFAULT 0,
  updated_at  timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, category_id)
);
CREATE TABLE product_similarities (
  product_id         bigint NOT NULL REFERENCES products ON DELETE CASCADE,
  similar_product_id bigint NOT NULL REFERENCES products ON DELETE CASCADE,
  score              real NOT NULL,
  PRIMARY KEY (product_id, similar_product_id),
  CHECK (product_id <> similar_product_id)
);
CREATE TABLE recommendations (
  user_id      bigint NOT NULL REFERENCES users ON DELETE CASCADE,
  product_id   bigint NOT NULL REFERENCES products ON DELETE CASCADE,
  score        real NOT NULL,
  reason       text,
  generated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, product_id)
);

-- Indexes (primary keys and UNIQUE constraints are already indexed)
CREATE INDEX ON categories (parent_id);
CREATE INDEX ON products (category_id, created_at DESC) WHERE status = 'active';
CREATE INDEX ON products (base_price) WHERE status = 'active';
CREATE INDEX ON products (created_at DESC) WHERE status = 'active' AND is_featured;
CREATE INDEX ON products (seller_id);
CREATE INDEX ON products USING gin (search);
CREATE INDEX ON products USING gin (name gin_trgm_ops);
CREATE INDEX ON product_images (product_id, position);
CREATE INDEX ON cart_items (variant_id);
CREATE INDEX ON wishlist_items (product_id);
CREATE INDEX ON orders (customer_id, created_at DESC);
CREATE INDEX ON orders (status, created_at DESC);
CREATE INDEX ON order_items (order_id);
CREATE INDEX ON order_items (variant_id);
CREATE INDEX ON order_items (seller_id);
CREATE INDEX ON payments (order_id);
CREATE INDEX ON shipments (seller_id, status);
CREATE INDEX ON reviews (product_id, created_at DESC);
CREATE INDEX ON conversations (seller_id);
CREATE INDEX ON messages (conversation_id, created_at DESC, id DESC);
CREATE INDEX ON browsing_events (user_id, created_at DESC);
CREATE INDEX ON browsing_events (product_id);
CREATE INDEX ON user_preferences (category_id);
CREATE INDEX ON product_similarities (product_id, score DESC);
CREATE INDEX ON product_similarities (similar_product_id);
CREATE INDEX ON recommendations (user_id, score DESC);
CREATE INDEX ON recommendations (product_id);

-- updated_at triggers for every table that has the column
DO $$
DECLARE t text;
BEGIN
  FOR t IN SELECT table_name FROM information_schema.columns
           WHERE table_schema = current_schema() AND column_name = 'updated_at'
  LOOP
    EXECUTE format('CREATE TRIGGER trg_updated_at BEFORE UPDATE ON %I
                    FOR EACH ROW EXECUTE FUNCTION set_updated_at()', t);
  END LOOP;
END $$;

