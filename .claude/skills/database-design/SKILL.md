---
name: database-design
description: Guides database schema design, indexing strategies, query optimization, and data modeling. Use when designing databases, writing migrations, or optimizing queries.
---

# Database Design Skill

Expert guidance for database schema design, query optimization, and data modeling best practices.

## Schema Design Principles

### Normalization Levels

**1NF (First Normal Form)**
- Eliminate repeating groups
- Each cell contains atomic values
- Each record is unique

```sql
-- BAD: Repeating groups
CREATE TABLE orders (
  id INT,
  customer_name VARCHAR(100),
  product1 VARCHAR(100),
  product2 VARCHAR(100),
  product3 VARCHAR(100)
);

-- GOOD: 1NF compliant
CREATE TABLE orders (
  id INT PRIMARY KEY,
  customer_name VARCHAR(100)
);

CREATE TABLE order_items (
  id INT PRIMARY KEY,
  order_id INT REFERENCES orders(id),
  product_name VARCHAR(100)
);
```

**2NF (Second Normal Form)**
- Meet 1NF requirements
- Remove partial dependencies (all non-key attributes depend on entire primary key)

```sql
-- BAD: customer_name depends only on customer_id, not composite key
CREATE TABLE order_items (
  order_id INT,
  product_id INT,
  customer_id INT,
  customer_name VARCHAR(100),  -- Partial dependency
  PRIMARY KEY (order_id, product_id)
);

-- GOOD: 2NF compliant
CREATE TABLE customers (
  id INT PRIMARY KEY,
  name VARCHAR(100)
);

CREATE TABLE order_items (
  order_id INT,
  product_id INT,
  customer_id INT REFERENCES customers(id),
  PRIMARY KEY (order_id, product_id)
);
```

**3NF (Third Normal Form)**
- Meet 2NF requirements
- Remove transitive dependencies (non-key attributes depend only on primary key)

```sql
-- BAD: city depends on zip_code, not customer_id
CREATE TABLE customers (
  id INT PRIMARY KEY,
  name VARCHAR(100),
  zip_code VARCHAR(10),
  city VARCHAR(100)  -- Transitive dependency
);

-- GOOD: 3NF compliant
CREATE TABLE zip_codes (
  code VARCHAR(10) PRIMARY KEY,
  city VARCHAR(100)
);

CREATE TABLE customers (
  id INT PRIMARY KEY,
  name VARCHAR(100),
  zip_code VARCHAR(10) REFERENCES zip_codes(code)
);
```

### When to Denormalize

Denormalize strategically for performance, but understand the trade-offs:

**Good use cases:**
- Read-heavy tables (analytics, reporting)
- Calculated values that are expensive to compute
- Frequently joined data in high-traffic queries

```sql
-- Denormalized for performance
CREATE TABLE order_summaries (
  order_id INT PRIMARY KEY,
  customer_name VARCHAR(100),        -- Denormalized from customers
  total_amount DECIMAL(10,2),        -- Calculated from order_items
  item_count INT,                    -- Calculated from order_items
  created_at TIMESTAMP WITH TIME ZONE
);

-- Keep normalized tables for source of truth
-- Use triggers, materialized views, or application code to sync
```

**Trade-offs:**
- Updates are more complex
- Data redundancy increases storage
- Risk of data inconsistency
- Use only when measured performance gain justifies complexity

### Naming Conventions

**Tables:**
- Plural nouns: `users`, `orders`, `products`
- Lowercase with underscores: `order_items`, `user_preferences`
- Join tables: alphabetical order `posts_tags` (not `tags_posts`)

**Columns:**
- Lowercase with underscores: `first_name`, `created_at`
- Boolean columns: `is_active`, `has_shipped`, `can_edit`
- Foreign keys: `user_id`, `order_id` (table_singular + _id)
- Avoid reserved words: `order`, `user`, `group` (use context: `purchase_order`)

**Indexes:**
- Descriptive: `idx_users_email`, `idx_orders_created_at`
- Composite: `idx_orders_user_id_created_at`
- Unique: `uniq_users_email`

### Primary Keys

**Auto-increment integers:**
```sql
CREATE TABLE users (
  id SERIAL PRIMARY KEY,  -- PostgreSQL
  -- id INT AUTO_INCREMENT PRIMARY KEY,  -- MySQL
  email VARCHAR(255) NOT NULL
);
```

**Pros:** Small, fast, sequential
**Cons:** Predictable, exposes record count, doesn't work across distributed systems

**UUIDs:**
```sql
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),  -- PostgreSQL
  email VARCHAR(255) NOT NULL
);
```

**Pros:** Globally unique, unpredictable, works in distributed systems
**Cons:** Larger (16 bytes vs 4-8), slower to index, harder to debug

**When to use UUIDs:**
- Distributed databases
- Publicly exposed IDs (security)
- Offline data generation
- Multi-tenant systems

**When to use integers:**
- Single database
- Internal IDs
- Performance-critical systems
- Sequential ordering matters

### Foreign Key Relationships

**Always define foreign keys:**
```sql
CREATE TABLE orders (
  id SERIAL PRIMARY KEY,
  user_id INT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Add index on foreign key for JOIN performance
CREATE INDEX idx_orders_user_id ON orders(user_id);
```

**Cascade options:**
- `ON DELETE CASCADE` - Delete child records when parent deleted
- `ON DELETE SET NULL` - Set foreign key to NULL
- `ON DELETE RESTRICT` - Prevent deletion if children exist (default, safest)
- `ON UPDATE CASCADE` - Update foreign key when parent key changes

## Data Types

### Choosing Appropriate Types

**Strings:**
```sql
-- Use VARCHAR with appropriate limit
email VARCHAR(255) NOT NULL,           -- Most emails < 255 chars
username VARCHAR(50) NOT NULL,         -- Usernames typically short
description VARCHAR(500),              -- Medium text

-- Use TEXT for unlimited length
bio TEXT,                              -- User biography
content TEXT,                          -- Article content

-- PostgreSQL: VARCHAR and TEXT perform identically
-- MySQL: VARCHAR is slightly faster, but limited to 65,535 bytes
```

**Integers:**
```sql
-- Choose size based on range
age SMALLINT,                -- -32,768 to 32,767
user_count INT,              -- -2B to 2B
view_count BIGINT,           -- -9 quintillion to 9 quintillion

-- Use UNSIGNED for non-negative values (MySQL)
page_views INT UNSIGNED,     -- 0 to 4B
```

**Decimals:**
```sql
-- NEVER use FLOAT/DOUBLE for money
price DECIMAL(10, 2),        -- 10 digits, 2 after decimal (12345678.90)
tax_rate DECIMAL(5, 4),      -- 0.0825 (8.25%)

-- FLOAT/DOUBLE only for scientific data where precision loss acceptable
latitude DOUBLE PRECISION,
longitude DOUBLE PRECISION
```

### Timestamp Handling

**Always use timezone-aware timestamps:**
```sql
-- PostgreSQL: TIMESTAMP WITH TIME ZONE (recommended)
CREATE TABLE events (
  id SERIAL PRIMARY KEY,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  scheduled_at TIMESTAMP WITH TIME ZONE
);

-- MySQL: Use DATETIME or TIMESTAMP
-- Store in UTC, convert in application layer
created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
```

**Best practices:**
- Store all times in UTC
- Convert to user timezone in application
- Use `WITH TIME ZONE` in PostgreSQL
- Never store timezone offset in separate column

### JSON/JSONB Columns

**When to use JSON:**
- Dynamic schemas (user preferences, metadata)
- API response caching
- Event logging
- Data you won't query frequently

```sql
-- PostgreSQL: Use JSONB (binary, faster, indexable)
CREATE TABLE users (
  id SERIAL PRIMARY KEY,
  email VARCHAR(255) NOT NULL,
  preferences JSONB DEFAULT '{}'::jsonb,
  metadata JSONB
);

-- Index JSON fields for queries
CREATE INDEX idx_users_preferences_theme
  ON users ((preferences->>'theme'));

-- Query JSON data
SELECT * FROM users
WHERE preferences->>'theme' = 'dark';
```

**When NOT to use JSON:**
- Data you'll query/filter frequently
- Relationships between entities
- Data requiring strict validation
- When you need foreign keys

### Enum vs Lookup Tables

**Enums - for static, rarely-changing values:**
```sql
-- PostgreSQL
CREATE TYPE order_status AS ENUM ('pending', 'processing', 'shipped', 'delivered', 'cancelled');

CREATE TABLE orders (
  id SERIAL PRIMARY KEY,
  status order_status DEFAULT 'pending'
);

-- MySQL
CREATE TABLE orders (
  id INT PRIMARY KEY,
  status ENUM('pending', 'processing', 'shipped', 'delivered', 'cancelled') DEFAULT 'pending'
);
```

**Pros:** Compact, type-safe, fast
**Cons:** Hard to change, no metadata, database-specific

**Lookup tables - for values that may grow:**
```sql
CREATE TABLE order_statuses (
  id SERIAL PRIMARY KEY,
  name VARCHAR(50) UNIQUE NOT NULL,
  description TEXT,
  display_order INT,
  is_active BOOLEAN DEFAULT TRUE
);

CREATE TABLE orders (
  id SERIAL PRIMARY KEY,
  status_id INT REFERENCES order_statuses(id)
);
```

**Pros:** Flexible, can add metadata, easy to change
**Cons:** Requires JOIN, more storage

**Decision matrix:**
- Static values (true/false, status codes) → ENUM
- Dynamic values (categories, tags) → Lookup table
- Needs metadata (descriptions, colors) → Lookup table
- User-configurable → Lookup table

## Indexing Strategies

### When to Add Indexes

**Always index:**
- Primary keys (automatic)
- Foreign keys (for JOINs)
- Columns in WHERE clauses
- Columns in ORDER BY
- Columns in GROUP BY

```sql
-- Foreign key index
CREATE INDEX idx_orders_user_id ON orders(user_id);

-- WHERE clause index
CREATE INDEX idx_users_email ON users(email);

-- ORDER BY index
CREATE INDEX idx_posts_created_at ON posts(created_at DESC);
```

### Composite Indexes

**Column order matters! Left to right:**
```sql
-- Good: Can use for (user_id), (user_id, created_at), (user_id, created_at, status)
CREATE INDEX idx_orders_user_created_status
  ON orders(user_id, created_at, status);

-- Query benefits from above index:
SELECT * FROM orders
WHERE user_id = 123
  AND created_at > '2025-01-01'
  AND status = 'pending';

-- Query DOES NOT benefit (user_id not in WHERE):
SELECT * FROM orders
WHERE created_at > '2025-01-01'
  AND status = 'pending';
```

**Ordering rules:**
1. Equality conditions first (`user_id = 123`)
2. Range conditions last (`created_at > '2025-01-01'`)
3. Most selective columns first

### Partial Indexes

**Index only relevant rows:**
```sql
-- Only index active users
CREATE INDEX idx_users_active_email
  ON users(email)
  WHERE is_active = TRUE;

-- Only index pending orders
CREATE INDEX idx_orders_pending_created
  ON orders(created_at)
  WHERE status = 'pending';

-- Only index non-null values
CREATE INDEX idx_users_reset_token
  ON users(reset_token)
  WHERE reset_token IS NOT NULL;
```

**Benefits:** Smaller index, faster updates, better performance

### Index-Only Scans

**Include all needed columns in index:**
```sql
-- Query only needs user_id and created_at
CREATE INDEX idx_orders_user_created
  ON orders(user_id, created_at);

-- This query can be answered from index alone (no table access)
SELECT user_id, created_at
FROM orders
WHERE user_id = 123;

-- PostgreSQL INCLUDE syntax (PostgreSQL 11+)
CREATE INDEX idx_orders_user_id_include
  ON orders(user_id)
  INCLUDE (created_at, total_amount);
```

### When NOT to Index

**Avoid indexes on:**
- Small tables (< 1000 rows) - full scan is faster
- Columns with low cardinality (gender, boolean) - unless partial index
- Columns updated frequently - index maintenance overhead
- Wide columns (TEXT, large VARCHAR) - index bloat

**Index overhead:**
- Every INSERT/UPDATE/DELETE must update indexes
- Indexes consume storage
- Too many indexes slow down writes
- Aim for 5-10 indexes per table maximum

## Query Optimization

### EXPLAIN ANALYZE Usage

**Always analyze slow queries:**
```sql
-- PostgreSQL
EXPLAIN ANALYZE
SELECT u.name, COUNT(o.id) as order_count
FROM users u
LEFT JOIN orders o ON o.user_id = u.id
GROUP BY u.id, u.name
ORDER BY order_count DESC
LIMIT 10;

-- MySQL
EXPLAIN
SELECT u.name, COUNT(o.id) as order_count
FROM users u
LEFT JOIN orders o ON o.user_id = u.id
GROUP BY u.id, u.name
ORDER BY order_count DESC
LIMIT 10;
```

**Look for:**
- Seq Scan (table scan) - consider adding index
- High cost values - optimize or add indexes
- Nested Loop on large tables - consider hash join
- Sort operations - add ORDER BY index
- Actual time vs planned time discrepancies

### N+1 Query Prevention

**BAD - N+1 queries:**
```sql
-- Application code fetches users
SELECT * FROM users LIMIT 10;

-- Then for each user, fetches orders (N queries)
SELECT * FROM orders WHERE user_id = 1;
SELECT * FROM orders WHERE user_id = 2;
-- ... 10 more queries
```

**GOOD - Single query with JOIN:**
```sql
SELECT
  u.*,
  o.id as order_id,
  o.total_amount,
  o.created_at as order_created_at
FROM users u
LEFT JOIN orders o ON o.user_id = u.id
WHERE u.id IN (1, 2, 3, 4, 5, 6, 7, 8, 9, 10);
```

**GOOD - Batch loading:**
```sql
-- Fetch users
SELECT * FROM users LIMIT 10;

-- Fetch ALL orders for those users in one query
SELECT * FROM orders WHERE user_id IN (1, 2, 3, 4, 5, 6, 7, 8, 9, 10);

-- Application groups orders by user_id
```

### Efficient JOINs

**Use appropriate JOIN type:**
```sql
-- INNER JOIN - only matching rows
SELECT u.name, o.total_amount
FROM users u
INNER JOIN orders o ON o.user_id = u.id;

-- LEFT JOIN - all users, even without orders
SELECT u.name, COUNT(o.id) as order_count
FROM users u
LEFT JOIN orders o ON o.user_id = u.id
GROUP BY u.id, u.name;

-- AVOID RIGHT JOIN - rewrite as LEFT JOIN for clarity
```

**JOIN optimization:**
- Index foreign keys
- Join on indexed columns
- Filter early (WHERE before JOIN when possible)
- Join smaller tables first

```sql
-- Good: Filter before JOIN
SELECT u.name, o.total_amount
FROM users u
INNER JOIN (
  SELECT * FROM orders WHERE created_at > '2025-01-01'
) o ON o.user_id = u.id
WHERE u.is_active = TRUE;
```

### Pagination Strategies

**OFFSET pagination (simple but slow):**
```sql
-- Page 1
SELECT * FROM posts ORDER BY created_at DESC LIMIT 10 OFFSET 0;

-- Page 100 (must scan 1000 rows to skip them!)
SELECT * FROM posts ORDER BY created_at DESC LIMIT 10 OFFSET 1000;
```

**Problems:**
- Performance degrades with page number
- Inconsistent results if data changes between pages
- Database must scan and discard skipped rows

**Keyset pagination (fast, consistent):**
```sql
-- Page 1
SELECT * FROM posts
ORDER BY created_at DESC, id DESC
LIMIT 10;

-- Page 2 (using last item from page 1)
SELECT * FROM posts
WHERE (created_at, id) < ('2025-01-15 10:30:00', 42)
ORDER BY created_at DESC, id DESC
LIMIT 10;
```

**Benefits:**
- Constant performance regardless of page
- Consistent results
- Uses index efficiently

**Requirements:**
- Needs stable sort order (add id as tie-breaker)
- Must expose cursor in API
- Harder to implement "jump to page N"

### Avoiding SELECT *

**BAD:**
```sql
SELECT * FROM users;  -- Fetches all columns
```

**Problems:**
- Wastes bandwidth
- Prevents index-only scans
- Breaks when columns added
- Slower parsing

**GOOD:**
```sql
SELECT id, name, email FROM users;
```

**Exception:** When you truly need all columns, SELECT * is fine

## Migrations

### Safe Migration Patterns

**Add column (safe):**
```sql
-- Add nullable column or column with default
ALTER TABLE users
  ADD COLUMN phone VARCHAR(20);

-- Add with default (PostgreSQL 11+ is instant, older versions lock table)
ALTER TABLE users
  ADD COLUMN is_verified BOOLEAN DEFAULT FALSE;
```

**Drop column (potentially unsafe):**
```sql
-- 1. Deploy code that doesn't use column
-- 2. Wait for all app servers to restart
-- 3. Then drop column
ALTER TABLE users
  DROP COLUMN deprecated_field;
```

**Rename column (unsafe - requires downtime or careful deployment):**
```sql
-- Option 1: Add new column, backfill, drop old (safe but slow)
ALTER TABLE users ADD COLUMN full_name VARCHAR(100);
UPDATE users SET full_name = name;
-- Deploy code using full_name
ALTER TABLE users DROP COLUMN name;

-- Option 2: Use database views for transition period
```

**Add NOT NULL constraint (careful!):**
```sql
-- BAD: Can fail if nulls exist, locks table
ALTER TABLE users
  ALTER COLUMN email SET NOT NULL;

-- GOOD: Backfill first, then add constraint
UPDATE users SET email = 'placeholder@example.com' WHERE email IS NULL;
ALTER TABLE users
  ALTER COLUMN email SET NOT NULL;
```

### Zero-Downtime Migrations

**Adding indexes:**
```sql
-- PostgreSQL: CONCURRENTLY avoids table lock
CREATE INDEX CONCURRENTLY idx_users_email ON users(email);

-- If it fails, drop and retry
DROP INDEX CONCURRENTLY IF EXISTS idx_users_email;
```

**Changing column types:**
```sql
-- Unsafe: Locks table
ALTER TABLE users
  ALTER COLUMN user_count TYPE BIGINT;

-- Safe: Add new column, backfill, swap
ALTER TABLE users ADD COLUMN user_count_new BIGINT;
UPDATE users SET user_count_new = user_count::BIGINT;
-- Deploy code using user_count_new
ALTER TABLE users DROP COLUMN user_count;
ALTER TABLE users RENAME COLUMN user_count_new TO user_count;
```

### Rollback Strategies

**Always make migrations reversible:**
```sql
-- Migration UP
CREATE TABLE new_table (
  id SERIAL PRIMARY KEY,
  name VARCHAR(100) NOT NULL
);

-- Migration DOWN
DROP TABLE IF EXISTS new_table;
```

**Destructive operations - backup first:**
```sql
-- Before dropping column, consider backup table
CREATE TABLE users_backup AS SELECT * FROM users;

-- Or at minimum, backup the column
ALTER TABLE users RENAME COLUMN old_field TO old_field_backup;
-- Later, after confirming:
ALTER TABLE users DROP COLUMN old_field_backup;
```

### Data Migrations vs Schema Migrations

**Schema migrations - DDL:**
```sql
CREATE TABLE products (
  id SERIAL PRIMARY KEY,
  name VARCHAR(100) NOT NULL
);

ALTER TABLE products ADD COLUMN price DECIMAL(10,2);
```

**Data migrations - DML:**
```sql
-- Backfill data
UPDATE users
SET timezone = 'UTC'
WHERE timezone IS NULL;

-- Transform data
UPDATE products
SET price_cents = ROUND(price * 100)
WHERE price_cents IS NULL;
```

**Best practices:**
- Separate schema and data migrations
- Data migrations should be idempotent
- Large data migrations: batch updates

```sql
-- Batch update (safer for large tables)
DO $$
DECLARE
  batch_size INT := 1000;
  affected INT;
BEGIN
  LOOP
    UPDATE users
    SET is_migrated = TRUE
    WHERE id IN (
      SELECT id FROM users
      WHERE is_migrated = FALSE
      LIMIT batch_size
    );

    GET DIAGNOSTICS affected = ROW_COUNT;
    EXIT WHEN affected = 0;

    COMMIT;  -- Commit each batch
  END LOOP;
END $$;
```

## Common Patterns

### Soft Deletes

**Add deleted_at column:**
```sql
CREATE TABLE posts (
  id SERIAL PRIMARY KEY,
  title VARCHAR(200) NOT NULL,
  content TEXT,
  deleted_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index for performance
CREATE INDEX idx_posts_deleted_at ON posts(deleted_at) WHERE deleted_at IS NULL;

-- Soft delete
UPDATE posts SET deleted_at = NOW() WHERE id = 123;

-- Query non-deleted
SELECT * FROM posts WHERE deleted_at IS NULL;

-- Restore
UPDATE posts SET deleted_at = NULL WHERE id = 123;

-- Hard delete
DELETE FROM posts WHERE deleted_at < NOW() - INTERVAL '30 days';
```

**Trade-offs:**
- Pros: Data recovery, audit trail, preserves foreign keys
- Cons: Queries need WHERE clause, unique constraints complicated, storage overhead

### Audit Trails

**Timestamp columns:**
```sql
CREATE TABLE users (
  id SERIAL PRIMARY KEY,
  email VARCHAR(255) NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- PostgreSQL: Auto-update trigger
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_users_updated_at
  BEFORE UPDATE ON users
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();
```

**Full audit log table:**
```sql
CREATE TABLE audit_log (
  id SERIAL PRIMARY KEY,
  table_name VARCHAR(50) NOT NULL,
  record_id INT NOT NULL,
  action VARCHAR(10) NOT NULL,  -- INSERT, UPDATE, DELETE
  old_values JSONB,
  new_values JSONB,
  user_id INT REFERENCES users(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_audit_log_table_record ON audit_log(table_name, record_id);
CREATE INDEX idx_audit_log_created_at ON audit_log(created_at);
```

### Polymorphic Associations

**Polymorphic pattern (use cautiously):**
```sql
-- A comment can belong to Post or Video
CREATE TABLE comments (
  id SERIAL PRIMARY KEY,
  commentable_type VARCHAR(50) NOT NULL,  -- 'Post' or 'Video'
  commentable_id INT NOT NULL,
  content TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_comments_commentable
  ON comments(commentable_type, commentable_id);
```

**Problems:**
- No foreign key constraints
- Difficult to maintain referential integrity
- Complex queries

**Better alternative - explicit tables:**
```sql
CREATE TABLE post_comments (
  id SERIAL PRIMARY KEY,
  post_id INT NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
  content TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE video_comments (
  id SERIAL PRIMARY KEY,
  video_id INT NOT NULL REFERENCES videos(id) ON DELETE CASCADE,
  content TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Or use a union view
CREATE VIEW all_comments AS
  SELECT id, 'post' as type, post_id as parent_id, content, created_at
  FROM post_comments
  UNION ALL
  SELECT id, 'video' as type, video_id as parent_id, content, created_at
  FROM video_comments;
```

### Multi-Tenancy Approaches

**Approach 1: Separate databases (most isolated)**
```sql
-- Each tenant gets own database
-- tenant_123_db, tenant_456_db, etc.
```
**Pros:** Complete isolation, easy to backup/restore individual tenants
**Cons:** Expensive, complex connection management, hard to aggregate

**Approach 2: Shared database, separate schemas (PostgreSQL)**
```sql
-- Each tenant gets own schema
CREATE SCHEMA tenant_123;
CREATE TABLE tenant_123.users (...);

CREATE SCHEMA tenant_456;
CREATE TABLE tenant_456.users (...);
```
**Pros:** Better isolation than shared table, easier backup per tenant
**Cons:** Schema management complexity, limited database support

**Approach 3: Shared tables with tenant_id (most common)**
```sql
CREATE TABLE users (
  id SERIAL PRIMARY KEY,
  tenant_id INT NOT NULL REFERENCES tenants(id),
  email VARCHAR(255) NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Critical: Index on tenant_id for performance
CREATE INDEX idx_users_tenant_id ON users(tenant_id);

-- Critical: Add tenant_id to all unique constraints
CREATE UNIQUE INDEX uniq_users_tenant_email ON users(tenant_id, email);

-- Always filter by tenant_id
SELECT * FROM users WHERE tenant_id = 123 AND email = 'user@example.com';
```
**Pros:** Simplest, most cost-effective, easy to aggregate
**Cons:** Risk of data leakage, must filter every query

**Row-Level Security (PostgreSQL):**
```sql
-- Enable RLS
ALTER TABLE users ENABLE ROW LEVEL SECURITY;

-- Create policy
CREATE POLICY tenant_isolation ON users
  USING (tenant_id = current_setting('app.current_tenant')::INT);

-- Set tenant in application
SET LOCAL app.current_tenant = '123';

-- Now queries automatically filter by tenant
SELECT * FROM users;  -- Only returns tenant 123 data
```

## What to Avoid

### Common Anti-Patterns

**1. EAV (Entity-Attribute-Value) tables:**
```sql
-- BAD: Generic schema loses all type safety
CREATE TABLE object_values (
  object_id INT,
  attribute_name VARCHAR(50),
  attribute_value TEXT
);

-- GOOD: Proper schema
CREATE TABLE users (
  id SERIAL PRIMARY KEY,
  name VARCHAR(100),
  email VARCHAR(255)
);
```

**2. Storing arrays/lists as comma-separated strings:**
```sql
-- BAD
CREATE TABLE posts (
  id SERIAL PRIMARY KEY,
  tags VARCHAR(255)  -- 'tech,programming,sql'
);

-- GOOD: Many-to-many relationship
CREATE TABLE tags (
  id SERIAL PRIMARY KEY,
  name VARCHAR(50) UNIQUE
);

CREATE TABLE post_tags (
  post_id INT REFERENCES posts(id),
  tag_id INT REFERENCES tags(id),
  PRIMARY KEY (post_id, tag_id)
);

-- Or use array type (PostgreSQL)
CREATE TABLE posts (
  id SERIAL PRIMARY KEY,
  tags TEXT[]
);
CREATE INDEX idx_posts_tags ON posts USING GIN(tags);
```

**3. Using files/BLOBs in database:**
```sql
-- BAD: Bloats database, slow backups
CREATE TABLE documents (
  id SERIAL PRIMARY KEY,
  file_content BYTEA  -- Storing entire file
);

-- GOOD: Store file path/URL
CREATE TABLE documents (
  id SERIAL PRIMARY KEY,
  file_path VARCHAR(500),  -- 's3://bucket/file.pdf'
  file_size BIGINT,
  mime_type VARCHAR(100)
);
```

**4. Premature optimization:**
```sql
-- Don't add 20 indexes on day one
-- Don't denormalize before measuring
-- Don't partition before you need it
-- Start simple, optimize based on real usage
```

### Performance Killers

**1. SELECT * in loops:**
```sql
-- BAD: Fetches all columns for every user
SELECT * FROM users WHERE is_active = TRUE;

-- GOOD: Only fetch what you need
SELECT id, email FROM users WHERE is_active = TRUE;
```

**2. Functions in WHERE clause:**
```sql
-- BAD: Prevents index usage
SELECT * FROM users WHERE LOWER(email) = 'user@example.com';

-- GOOD: Store lowercase, or use functional index
CREATE INDEX idx_users_email_lower ON users(LOWER(email));
```

**3. OR conditions across columns:**
```sql
-- BAD: May not use indexes efficiently
SELECT * FROM users WHERE email = 'x' OR phone = 'y';

-- BETTER: UNION
SELECT * FROM users WHERE email = 'x'
UNION
SELECT * FROM users WHERE phone = 'y';
```

**4. Implicit type conversions:**
```sql
-- BAD: user_id is INT, but comparing with string
SELECT * FROM orders WHERE user_id = '123';

-- GOOD: Use correct type
SELECT * FROM orders WHERE user_id = 123;
```

**5. NOT IN with subquery:**
```sql
-- BAD: May be slow on large tables
SELECT * FROM users WHERE id NOT IN (SELECT user_id FROM banned_users);

-- BETTER: LEFT JOIN
SELECT u.* FROM users u
LEFT JOIN banned_users b ON b.user_id = u.id
WHERE b.user_id IS NULL;

-- Or use NOT EXISTS
SELECT * FROM users u
WHERE NOT EXISTS (SELECT 1 FROM banned_users b WHERE b.user_id = u.id);
```

### Security Issues

**1. SQL Injection - ALWAYS use parameterized queries:**
```sql
-- BAD: Vulnerable to SQL injection
query = "SELECT * FROM users WHERE email = '" + user_input + "'"

-- GOOD: Parameterized query (syntax varies by language)
query = "SELECT * FROM users WHERE email = ?"
execute(query, [user_input])

-- Or prepared statements
PREPARE stmt FROM 'SELECT * FROM users WHERE email = ?';
EXECUTE stmt USING @email;
```

**2. Storing passwords in plain text:**
```sql
-- BAD: Never store plain text passwords
CREATE TABLE users (
  id SERIAL PRIMARY KEY,
  password VARCHAR(100)  -- Plain text
);

-- GOOD: Store hashed passwords
CREATE TABLE users (
  id SERIAL PRIMARY KEY,
  password_hash VARCHAR(255)  -- bcrypt/argon2 hash
);

-- Hash in application layer, never in database
-- Use bcrypt, argon2, or scrypt
```

**3. Exposing internal IDs:**
```sql
-- If IDs are sequential integers, consider UUIDs for public APIs
-- Or use separate public_id column

CREATE TABLE orders (
  id SERIAL PRIMARY KEY,
  public_id UUID UNIQUE DEFAULT gen_random_uuid(),
  user_id INT REFERENCES users(id)
);

-- Expose public_id in API, use id internally
```

**4. Missing constraints:**
```sql
-- BAD: No constraints
CREATE TABLE users (
  id SERIAL PRIMARY KEY,
  email VARCHAR(255)
);

-- GOOD: Enforce data integrity
CREATE TABLE users (
  id SERIAL PRIMARY KEY,
  email VARCHAR(255) NOT NULL UNIQUE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW() NOT NULL,
  CONSTRAINT email_format CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')
);
```

## Quick Reference

### Decision Trees

**Choosing a data type:**
```
Need to store a number?
  └─ Money? → DECIMAL(10,2)
  └─ Integer?
      └─ < 32K? → SMALLINT
      └─ < 2B? → INT
      └─ Larger? → BIGINT
  └─ Scientific? → DOUBLE PRECISION

Need to store text?
  └─ Known max length? → VARCHAR(n)
  └─ Unlimited length? → TEXT
  └─ Fixed length? → CHAR(n)

Need to store true/false? → BOOLEAN

Need to store date/time?
  └─ Just date? → DATE
  └─ Date and time? → TIMESTAMP WITH TIME ZONE

Need to store JSON? → JSONB (PostgreSQL)
```

**Choosing normalization level:**
```
Is this a new project? → Start with 3NF
Is performance suffering? → Measure first, then consider denormalization
Is this a reporting/analytics table? → Denormalization often appropriate
Is this transactional data? → Keep normalized
```

**Choosing primary key:**
```
Distributed system? → UUID
Need to expose IDs publicly? → UUID
Single database, internal use? → Auto-increment integer
Need sequential ordering? → Auto-increment integer
```

**Choosing pagination:**
```
Need to jump to arbitrary pages? → OFFSET (accept performance trade-off)
Sequential browsing only? → Keyset pagination
Infinite scroll? → Keyset pagination
Performance critical? → Keyset pagination
```

---

## When to Use This Skill

Activate this skill when:
- Designing a new database schema
- Adding tables or columns
- Writing complex queries
- Optimizing slow queries
- Planning data migrations
- Setting up multi-tenancy
- Reviewing database-related code
- Choosing between architectural approaches

This skill provides the foundation for scalable, maintainable, and performant database design.
