---
name: testing-strategies
description: Guides test writing with patterns for unit, integration, and e2e tests. Covers test organization, mocking strategies, and what to test. Use when writing tests or setting up test infrastructure.
---

# Testing Strategies Skill

## 1. Testing Pyramid

The testing pyramid guides how to balance different types of tests:

```
        /\
       /E2E\      <- Few, expensive, slow (10%)
      /------\
     /  INT   \   <- More, moderate cost (20%)
    /----------\
   /    UNIT    \ <- Many, cheap, fast (70%)
  /--------------\
```

### Unit Tests
**When to use**: Testing individual functions, classes, or components in isolation
**Cost**: Low (fast, cheap to write and maintain)
**Benefits**: Quick feedback, easy to debug, high coverage
**Examples**: Pure functions, business logic, utility methods

### Integration Tests
**When to use**: Testing how multiple components work together
**Cost**: Medium (slower, more setup required)
**Benefits**: Catch interface issues, test real interactions
**Examples**: Database operations, API endpoints, service layer

### E2E Tests
**When to use**: Testing critical user journeys through the entire system
**Cost**: High (slow, brittle, expensive to maintain)
**Benefits**: Test real user scenarios, catch system-level issues
**Examples**: Login flow, checkout process, critical workflows

### Recommended Ratio: 70/20/10
- 70% Unit tests: Fast, isolated, comprehensive coverage
- 20% Integration tests: Key interactions and data flows
- 10% E2E tests: Critical user paths only

**Anti-pattern**: Inverted pyramid (too many E2E tests, few unit tests)

---

## 2. Unit Testing Best Practices

### AAA Pattern: Arrange, Act, Assert

```javascript
test('calculates total price with discount', () => {
  // Arrange: Set up test data
  const cart = { items: [10, 20, 30], discountPercent: 10 };

  // Act: Execute the function under test
  const total = calculateTotal(cart);

  // Assert: Verify the result
  expect(total).toBe(54); // (10+20+30) * 0.9
});
```

### One Assertion Per Test (When Practical)

**Good**: Single logical assertion
```javascript
test('validates email format', () => {
  expect(isValidEmail('user@example.com')).toBe(true);
});

test('rejects invalid email format', () => {
  expect(isValidEmail('not-an-email')).toBe(false);
});
```

**Acceptable**: Multiple assertions for same logical concept
```javascript
test('creates user with correct properties', () => {
  const user = createUser('Alice', 'alice@example.com');
  expect(user.name).toBe('Alice');
  expect(user.email).toBe('alice@example.com');
  expect(user.createdAt).toBeInstanceOf(Date);
});
```

### Test Naming Conventions

**Format**: `test('should [expected behavior] when [condition]')`

```javascript
// Good: Descriptive, explains behavior
test('should return empty array when no items match filter', () => { ... });
test('should throw error when user is not authenticated', () => { ... });

// Bad: Vague, tests implementation
test('filter function', () => { ... });
test('test error', () => { ... });
```

### Testing Pure Functions vs Side Effects

**Pure functions**: Easy to test, no mocks needed
```javascript
// Pure function
function add(a, b) {
  return a + b;
}

test('adds two numbers', () => {
  expect(add(2, 3)).toBe(5);
});
```

**Side effects**: Require mocks or spies
```javascript
// Function with side effect
function saveUser(user) {
  database.insert(user);
  logger.log(`User ${user.name} saved`);
}

test('saves user to database', () => {
  const mockDb = { insert: jest.fn() };
  const mockLogger = { log: jest.fn() };

  saveUser({ name: 'Alice' }, mockDb, mockLogger);

  expect(mockDb.insert).toHaveBeenCalledWith({ name: 'Alice' });
  expect(mockLogger.log).toHaveBeenCalledWith('User Alice saved');
});
```

### Code Coverage Goals

**Aim for 80% coverage, not 100%**
- 80% is practical and valuable
- 100% often leads to testing trivial code
- Focus on critical paths and edge cases
- Use coverage to find gaps, not as absolute metric

---

## 3. Mocking Strategies

### When to Mock

**DO mock**:
- External services (APIs, third-party services)
- Databases (for unit tests)
- File system operations
- Network calls
- Time/dates (for deterministic tests)
- Random number generation

```javascript
// Mock external API
test('fetches user data from API', async () => {
  const mockFetch = jest.fn().mockResolvedValue({
    json: () => ({ id: 1, name: 'Alice' })
  });

  const user = await fetchUser(1, mockFetch);
  expect(user.name).toBe('Alice');
});
```

### When NOT to Mock

**DON'T mock**:
- Your own business logic (test it for real)
- Simple data structures
- Pure functions
- Value objects

```javascript
// Bad: Over-mocking your own code
test('calculates order total', () => {
  const mockItem = { getPrice: jest.fn().mockReturnValue(10) };
  // This should just use real Item objects!
});

// Good: Test real objects
test('calculates order total', () => {
  const items = [
    new Item('Book', 10),
    new Item('Pen', 5)
  ];
  expect(calculateTotal(items)).toBe(15);
});
```

### Mock vs Stub vs Spy

**Mock**: Replace entire object with test double
```javascript
const mockDb = { insert: jest.fn(), find: jest.fn() };
```

**Stub**: Provide canned responses
```javascript
const stubApi = { getUser: () => ({ id: 1, name: 'Alice' }) };
```

**Spy**: Watch real object's methods
```javascript
const logger = new Logger();
const spy = jest.spyOn(logger, 'log');
logger.log('test');
expect(spy).toHaveBeenCalledWith('test');
```

### Dependency Injection for Testability

**Bad**: Hard-coded dependencies
```javascript
function saveUser(user) {
  database.insert(user); // Hard to test!
}
```

**Good**: Inject dependencies
```javascript
function saveUser(user, db = database) {
  db.insert(user); // Easy to test with mock!
}

test('saves user', () => {
  const mockDb = { insert: jest.fn() };
  saveUser({ name: 'Alice' }, mockDb);
  expect(mockDb.insert).toHaveBeenCalled();
});
```

### Avoiding Mock Hell

**Anti-pattern**: Too much setup
```javascript
// Mock hell: 20 lines of mocks for 1 line of test
const mockA = { method: jest.fn() };
const mockB = { method: jest.fn() };
const mockC = { method: jest.fn() };
// ... many more mocks ...

// This is a sign your code needs refactoring!
```

**Solution**: If mocking is painful, simplify your code
- Extract pure functions (no mocks needed)
- Use dependency injection
- Consider if you're writing an integration test disguised as unit test

---

## 4. Integration Testing

### Testing Database Operations

**Use test transactions or separate test database**:

```javascript
describe('User repository', () => {
  beforeEach(async () => {
    await db.beginTransaction();
  });

  afterEach(async () => {
    await db.rollback(); // Clean state for next test
  });

  test('creates user in database', async () => {
    const user = await userRepo.create({ name: 'Alice' });
    const found = await userRepo.findById(user.id);
    expect(found.name).toBe('Alice');
  });
});
```

### Testing API Endpoints

```javascript
describe('POST /users', () => {
  test('creates user and returns 201', async () => {
    const response = await request(app)
      .post('/users')
      .send({ name: 'Alice', email: 'alice@example.com' })
      .expect(201);

    expect(response.body.name).toBe('Alice');
  });

  test('returns 400 for invalid email', async () => {
    await request(app)
      .post('/users')
      .send({ name: 'Alice', email: 'invalid' })
      .expect(400);
  });
});
```

### Test Containers / Test Databases

**Best practice**: Use Docker containers for integration tests

```javascript
// Using testcontainers
beforeAll(async () => {
  postgresContainer = await new PostgreSqlContainer().start();
  db = await connectToDb(postgresContainer.getConnectionUri());
});

afterAll(async () => {
  await db.close();
  await postgresContainer.stop();
});
```

### Cleanup Strategies

**Option 1: Transactions** (fastest)
```javascript
beforeEach(() => db.beginTransaction());
afterEach(() => db.rollback());
```

**Option 2: Truncation** (when transactions don't work)
```javascript
afterEach(() => db.truncateAllTables());
```

**Option 3: Fresh database** (slowest, most isolated)
```javascript
beforeEach(() => db.migrate());
afterEach(() => db.drop());
```

---

## 5. E2E Testing

### When E2E Is Worth the Cost

**DO write E2E tests for**:
- Critical business flows (checkout, payment, signup)
- Flows that cross multiple services
- User-facing workflows that must not break

**DON'T write E2E tests for**:
- Everything (too slow and brittle)
- Things already covered by unit/integration tests
- Minor features or edge cases

### Playwright/Cypress Basics

```javascript
// Playwright example
test('user can complete checkout', async ({ page }) => {
  await page.goto('/products');
  await page.click('[data-testid="add-to-cart"]');
  await page.click('[data-testid="checkout"]');

  await page.fill('[name="email"]', 'user@example.com');
  await page.fill('[name="card"]', '4111111111111111');
  await page.click('[data-testid="submit-payment"]');

  await expect(page.locator('.success-message')).toBeVisible();
});
```

### Avoiding Flaky Tests

**Use data-testid attributes** (not CSS selectors that change)
```html
<!-- Good -->
<button data-testid="submit-button">Submit</button>

<!-- Bad: CSS classes change -->
<button class="btn btn-primary btn-lg">Submit</button>
```

**Wait for elements explicitly**
```javascript
// Good: Wait for element
await page.waitForSelector('[data-testid="success"]');

// Bad: Arbitrary timeout
await page.waitForTimeout(3000); // Flaky!
```

**Use deterministic data**
```javascript
// Good: Create test user
await createTestUser({ id: 'test-123', name: 'Test User' });

// Bad: Rely on random data
await page.fill('[name="email"]', `user${Math.random()}@example.com`);
```

### Test Data Management

**Option 1: Seed data before tests**
```javascript
beforeEach(async () => {
  await db.seed([
    { id: 1, name: 'Test Product', price: 10 }
  ]);
});
```

**Option 2: API calls to set up data**
```javascript
test('user can view their order', async ({ page }) => {
  const order = await createOrderViaApi({ userId: 'test-123' });
  await page.goto(`/orders/${order.id}`);
  // ...
});
```

### CI/CD Integration

**Run E2E tests in CI pipeline**:
```yaml
# GitHub Actions example
- name: Run E2E tests
  run: npx playwright test
  env:
    CI: true

- name: Upload test artifacts
  if: failure()
  uses: actions/upload-artifact@v3
  with:
    name: playwright-screenshots
    path: test-results/
```

---

## 6. Test Organization

### File Structure

**Option 1: Co-located** (recommended for small projects)
```
src/
  user.ts
  user.test.ts
  order.ts
  order.test.ts
```

**Option 2: Separate test folder** (recommended for large projects)
```
src/
  user.ts
  order.ts
tests/
  unit/
    user.test.ts
    order.test.ts
  integration/
    api.test.ts
  e2e/
    checkout.test.ts
```

### Describe/It Blocks (BDD Style)

```javascript
describe('UserService', () => {
  describe('createUser', () => {
    it('should create user with valid data', () => { ... });
    it('should throw error for duplicate email', () => { ... });
    it('should hash password before saving', () => { ... });
  });

  describe('findUser', () => {
    it('should return user by id', () => { ... });
    it('should return null for non-existent user', () => { ... });
  });
});
```

### Setup and Teardown

```javascript
describe('Database tests', () => {
  // Runs once before all tests in this describe block
  beforeAll(async () => {
    await db.connect();
  });

  // Runs before each test
  beforeEach(async () => {
    await db.clearTables();
  });

  // Runs after each test
  afterEach(async () => {
    await db.rollback();
  });

  // Runs once after all tests in this describe block
  afterAll(async () => {
    await db.disconnect();
  });
});
```

### Shared Fixtures and Factories

**Test factories** (avoid duplication):
```javascript
// factories/user.factory.js
export function createTestUser(overrides = {}) {
  return {
    id: 'test-123',
    name: 'Test User',
    email: 'test@example.com',
    createdAt: new Date('2024-01-01'),
    ...overrides
  };
}

// Usage in tests
test('user has correct name', () => {
  const user = createTestUser({ name: 'Alice' });
  expect(user.name).toBe('Alice');
});
```

---

## 7. What to Test

### Critical Paths (Always Test)

**Business logic**:
```javascript
test('applies discount to order total', () => { ... });
test('prevents negative inventory', () => { ... });
test('calculates tax correctly', () => { ... });
```

**Authentication/Authorization**:
```javascript
test('requires authentication for protected routes', () => { ... });
test('prevents users from accessing other users data', () => { ... });
```

### Edge Cases

**Input validation**:
```javascript
test('rejects negative prices', () => { ... });
test('handles empty arrays', () => { ... });
test('validates email format', () => { ... });
```

**Boundary conditions**:
```javascript
test('handles maximum quantity', () => { ... });
test('handles zero-length strings', () => { ... });
test('handles dates at year boundaries', () => { ... });
```

### Error Handling

**Expected errors**:
```javascript
test('throws error when user not found', () => {
  expect(() => getUser('invalid-id')).toThrow('User not found');
});

test('returns 404 for missing resource', async () => {
  await request(app).get('/users/999').expect(404);
});
```

### What NOT to Test

**Framework code**:
```javascript
// Don't test: React's useState works
test('useState updates state', () => { ... }); // ❌

// Do test: Your component uses state correctly
test('counter increments when button clicked', () => { ... }); // ✅
```

**Trivial getters/setters**:
```javascript
// Don't test
test('getName returns name', () => {
  const user = new User('Alice');
  expect(user.getName()).toBe('Alice'); // ❌ Too trivial
});
```

**Third-party libraries**:
```javascript
// Don't test: lodash's _.map works
test('lodash map function', () => { ... }); // ❌

// Do test: Your usage of lodash is correct
test('transforms user data correctly', () => { ... }); // ✅
```

---

## 8. What to Avoid

### Flaky Test Patterns

**Avoid timing-dependent tests**:
```javascript
// Flaky: Depends on timing
test('animation completes', async () => {
  startAnimation();
  await sleep(1000);
  expect(isComplete()).toBe(true); // Might fail if slow!
});

// Better: Wait for condition
test('animation completes', async () => {
  startAnimation();
  await waitFor(() => expect(isComplete()).toBe(true));
});
```

**Avoid test interdependence**:
```javascript
// Flaky: Tests depend on order
let sharedState;

test('test A', () => {
  sharedState = { value: 1 };
});

test('test B', () => {
  expect(sharedState.value).toBe(1); // Breaks if test A doesn't run!
});

// Better: Each test is independent
test('test A', () => {
  const state = { value: 1 };
  // ...
});

test('test B', () => {
  const state = { value: 1 };
  // ...
});
```

### Testing Implementation Details

**Avoid testing internal state**:
```javascript
// Bad: Tests implementation
test('counter uses useState', () => {
  const { result } = renderHook(() => useCounter());
  expect(result.current._internalState).toBeDefined(); // ❌
});

// Good: Tests behavior
test('counter increments', () => {
  const { result } = renderHook(() => useCounter());
  act(() => result.current.increment());
  expect(result.current.count).toBe(1); // ✅
});
```

### Slow Test Suites

**Avoid unnecessary E2E tests**:
- If unit test can cover it, use unit test
- Don't E2E test every edge case

**Parallelize when possible**:
```javascript
// jest.config.js
module.exports = {
  maxWorkers: '50%', // Use half of CPU cores
};
```

**Optimize database tests**:
- Use transactions instead of truncation
- Seed only necessary data
- Use in-memory databases for unit tests

### Over-Mocking

**Avoid mocking everything**:
```javascript
// Over-mocked: Testing nothing real
test('processes order', () => {
  const mockValidate = jest.fn().mockReturnValue(true);
  const mockCalculate = jest.fn().mockReturnValue(100);
  const mockSave = jest.fn();

  processOrder(mockValidate, mockCalculate, mockSave);

  expect(mockSave).toHaveBeenCalled();
  // What are we actually testing? Just that mocks were called!
});

// Better: Test real logic, mock only external dependencies
test('processes order', () => {
  const mockPaymentGateway = { charge: jest.fn() };
  const order = { items: [{ price: 10 }], customerId: '123' };

  processOrder(order, mockPaymentGateway);

  expect(mockPaymentGateway.charge).toHaveBeenCalledWith(10);
});
```

---

## Quick Reference: Test Type Decision Tree

```
Need to test something?
  │
  ├─ Is it a pure function or isolated component?
  │  └─ YES → Unit test
  │
  ├─ Does it interact with database or external service?
  │  └─ YES → Integration test (with test DB/mocks)
  │
  ├─ Is it a critical user flow?
  │  └─ YES → E2E test (Playwright/Cypress)
  │
  └─ Is it framework code or trivial?
     └─ YES → Don't test it!
```

---

## Framework-Specific Notes

### Jest / Vitest (JavaScript/TypeScript)
```javascript
test('example', () => {
  expect(add(1, 2)).toBe(3);
});
```

### pytest (Python)
```python
def test_example():
    assert add(1, 2) == 3
```

### RSpec (Ruby)
```ruby
it 'adds two numbers' do
  expect(add(1, 2)).to eq(3)
end
```

### Go (testing package)
```go
func TestAdd(t *testing.T) {
    result := Add(1, 2)
    if result != 3 {
        t.Errorf("Expected 3, got %d", result)
    }
}
```

---

## Summary: Testing Principles

1. **Follow the testing pyramid**: Mostly unit, some integration, few E2E
2. **Test behavior, not implementation**: Focus on what, not how
3. **Keep tests simple**: If tests are complex, simplify the code
4. **Mock external dependencies only**: Test your code for real
5. **Make tests deterministic**: No random data or timing dependencies
6. **One logical assertion per test**: Easy to debug when it fails
7. **Write tests first or alongside code**: Not as an afterthought
8. **Aim for 80% coverage**: Focus on critical paths, not 100%

---

**When to use this skill**: Anytime you're writing tests, setting up test infrastructure, or reviewing test quality. This skill helps you write effective, maintainable tests that catch bugs without slowing down development.
