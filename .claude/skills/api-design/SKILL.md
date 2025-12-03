---
name: api-design
description: Guides REST and GraphQL API design with best practices for endpoints, authentication, error handling, and documentation. Use when building backends, APIs, or integrations.
---

# API Design Skill

Practical guidance for building RESTful and GraphQL APIs that are intuitive, secure, and maintainable.

## The Problem

Poorly designed APIs create friction for developers: confusing endpoints, inconsistent error handling, unclear documentation, and security vulnerabilities. Good API design reduces integration time and support burden.

## Instructions

Design APIs that are predictable, secure, and well-documented. Focus on these key areas:

### REST API Best Practices

**Resource Naming**
- Use plural nouns: `/users`, `/orders`, `/products` (not `/user`, `/getUsers`)
- No verbs in URLs: `/users/123` not `/getUser/123` (HTTP methods are the verbs)
- Hierarchical relationships: `/users/123/orders` for nested resources
- Use kebab-case for multi-word resources: `/order-items`, `/user-preferences`

**HTTP Methods (Use Correctly)**
- `GET` - Retrieve data (safe, idempotent, cacheable)
- `POST` - Create new resource (not idempotent)
- `PUT` - Full resource replacement (idempotent)
- `PATCH` - Partial update (idempotent)
- `DELETE` - Remove resource (idempotent)

**Status Codes (The Essential Ones)**
- `200 OK` - Successful GET, PUT, PATCH, DELETE
- `201 Created` - Successful POST with new resource
- `204 No Content` - Successful DELETE with no response body
- `400 Bad Request` - Invalid input/validation failure
- `401 Unauthorized` - Missing or invalid authentication
- `403 Forbidden` - Authenticated but not authorized
- `404 Not Found` - Resource doesn't exist
- `409 Conflict` - State conflict (duplicate email, version mismatch)
- `422 Unprocessable Entity` - Validation errors (detailed)
- `429 Too Many Requests` - Rate limit exceeded
- `500 Internal Server Error` - Unexpected server error

**Pagination Patterns**

Cursor-based (recommended for large datasets):
```
GET /users?cursor=eyJpZCI6MTIzfQ&limit=20

Response:
{
  "data": [...],
  "pagination": {
    "next_cursor": "eyJpZCI6MTQzfQ",
    "has_more": true
  }
}
```

Offset-based (simpler, less scalable):
```
GET /users?offset=40&limit=20

Response:
{
  "data": [...],
  "pagination": {
    "offset": 40,
    "limit": 20,
    "total": 1247
  }
}
```

**Filtering and Sorting**
```
GET /products?category=electronics&min_price=100&max_price=500&sort=-created_at,name
```

- Use query parameters for filters
- Use `-` prefix for descending sort
- Comma-separate multiple sort fields
- Document all supported filters

### GraphQL Best Practices

**Schema Design Principles**
- Keep types focused and cohesive
- Use nullable fields for optional data (non-null only when guaranteed)
- Prefer specific types over generic scalars (use `DateTime` not `String`)
- Name mutations with action verbs: `createUser`, `updateProduct`, `deleteOrder`

**Query vs Mutation Conventions**
```graphql
# Queries - read operations
type Query {
  user(id: ID!): User
  users(filter: UserFilter, limit: Int = 20): UserConnection!
}

# Mutations - write operations
type Mutation {
  createUser(input: CreateUserInput!): CreateUserPayload!
  updateUser(id: ID!, input: UpdateUserInput!): UpdateUserPayload!
}

# Return payloads with data + errors
type CreateUserPayload {
  user: User
  errors: [UserError!]!
}
```

**Error Handling in GraphQL**
- Use `errors` field in payload types for validation errors
- Reserve GraphQL errors array for system/auth failures
- Return partial data when possible

```graphql
mutation {
  createUser(input: { email: "invalid" }) {
    user {
      id
      email
    }
    errors {
      field
      message
    }
  }
}
```

**N+1 Query Prevention**
- Use DataLoader pattern for batching
- Implement in resolvers to batch database queries
- Cache within single request context

```javascript
// DataLoader example (Node.js)
const userLoader = new DataLoader(async (ids) => {
  const users = await db.users.findMany({ where: { id: { in: ids } } });
  return ids.map(id => users.find(u => u.id === id));
});
```

### Authentication & Authorization

**JWT vs Session-Based**

Use JWT when:
- Building mobile apps or SPAs
- Need stateless authentication
- Microservices architecture
- Short-lived tokens (15 min) + refresh tokens

Use Sessions when:
- Server-rendered web apps
- Need instant token revocation
- Lower security requirements for token storage

**API Key Patterns**
```
Authorization: Bearer <api_key>
```

- Never pass API keys in URLs (logs will capture them)
- Use different keys for different environments
- Support key rotation without downtime
- Include key metadata (name, last used, permissions)

**OAuth 2.0 Flows**
- **Authorization Code** - Web apps with backend (most secure)
- **PKCE** - Mobile/SPA apps (secure without client secret)
- **Client Credentials** - Service-to-service (M2M)
- **Implicit** - Deprecated, don't use

**Rate Limiting Headers**
```
X-RateLimit-Limit: 1000
X-RateLimit-Remaining: 847
X-RateLimit-Reset: 1735689600
Retry-After: 3600
```

### Error Response Format

**Consistent Structure**
```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid input data",
    "details": [
      {
        "field": "email",
        "message": "Must be a valid email address"
      },
      {
        "field": "age",
        "message": "Must be at least 18"
      }
    ],
    "request_id": "req_abc123",
    "timestamp": "2025-12-03T10:30:00Z"
  }
}
```

**Error Codes vs Messages**
- Use machine-readable codes: `VALIDATION_ERROR`, `RESOURCE_NOT_FOUND`, `RATE_LIMIT_EXCEEDED`
- Include human-readable messages
- Never expose internal implementation details in messages
- Include request_id for support/debugging

**Validation Error Format**
```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid input",
    "details": [
      {
        "field": "users[0].email",
        "code": "INVALID_FORMAT",
        "message": "Must be valid email"
      }
    ]
  }
}
```

### API Documentation

**OpenAPI/Swagger Basics**
```yaml
openapi: 3.0.0
info:
  title: User API
  version: 1.0.0
paths:
  /users:
    post:
      summary: Create new user
      requestBody:
        required: true
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/CreateUserInput'
      responses:
        '201':
          description: User created
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/User'
```

**Required Documentation Elements**
- Base URL and versioning strategy
- Authentication methods with examples
- All endpoints with request/response schemas
- Error codes and what they mean
- Rate limits and pagination
- Example requests with cURL
- Changelog for API versions

**Example Request/Response Pairs**

Always show real examples:
```markdown
### Create User

POST /v1/users

Request:
{
  "email": "jane@example.com",
  "name": "Jane Doe",
  "role": "admin"
}

Response: 201 Created
{
  "id": "usr_abc123",
  "email": "jane@example.com",
  "name": "Jane Doe",
  "role": "admin",
  "created_at": "2025-12-03T10:30:00Z"
}
```

### What to Avoid

**Common Anti-Patterns**
- Verbs in resource URLs: `/getUsers`, `/createOrder`
- Inconsistent naming: `/users` vs `/get-products`
- Returning 200 for errors with `{ success: false }`
- Exposing database IDs without consideration (use UUIDs or prefixed IDs)
- No versioning strategy (`/v1/` in URL or `Accept: application/vnd.api.v1+json`)
- Nested routes beyond 2 levels: `/users/123/orders/456/items/789` (use query params)

**Security Pitfalls**
- API keys in URLs or query parameters (use headers)
- No rate limiting (DDoS vulnerability)
- Verbose error messages exposing internal details
- CORS misconfiguration (`*` in production)
- Missing input validation
- Using GET for state-changing operations
- No HTTPS enforcement

**Performance Issues**
- No pagination on list endpoints
- N+1 queries in GraphQL (use DataLoader)
- Missing database indexes on filter fields
- No caching headers on cacheable resources
- Over-fetching data (return only requested fields)
- No compression (enable gzip/brotli)

### Versioning Strategies

**URL Versioning (Recommended for REST)**
```
/v1/users
/v2/users
```
Pros: Explicit, easy to route, clear deprecation
Cons: Pollutes URL space

**Header Versioning**
```
Accept: application/vnd.api.v2+json
```
Pros: Clean URLs, follows HTTP standards
Cons: Less visible, harder to test in browser

**Never version** within same major version for:
- Adding new optional fields
- Adding new endpoints
- Fixing bugs

**Always version** for:
- Removing fields
- Changing field types
- Changing authentication methods
- Breaking query parameter behavior

## Key Principles

1. **Consistency over cleverness** - Predictable patterns reduce cognitive load
2. **Security by default** - Authentication, rate limiting, and validation are not optional
3. **Document everything** - If it's not documented, it doesn't exist
4. **Fail fast with clear errors** - Validation errors should tell developers exactly what to fix
5. **Version early** - Plan for v2 from day 1

## Example: Good vs Bad API Design

**Bad**
```
POST /getUsers?filter=active
Response: 200 OK
{
  "success": false,
  "msg": "Database connection failed"
}
```

**Good**
```
GET /v1/users?status=active&limit=20
Response: 500 Internal Server Error
{
  "error": {
    "code": "INTERNAL_ERROR",
    "message": "An unexpected error occurred",
    "request_id": "req_abc123"
  }
}
```

## Testing Checklist

Before shipping an API:
- [ ] All endpoints have OpenAPI documentation
- [ ] Authentication works and returns proper 401/403
- [ ] Rate limiting returns 429 with Retry-After header
- [ ] Validation errors return 400/422 with field-level details
- [ ] All list endpoints support pagination
- [ ] CORS configured correctly for allowed origins
- [ ] HTTPS enforced (no HTTP in production)
- [ ] Error responses don't leak sensitive information
- [ ] Versioning strategy documented and implemented
