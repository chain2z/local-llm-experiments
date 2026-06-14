const request = require('supertest');
const { app, calculatorHelpers } = require('../server');

describe('Calculator API', () => {
  beforeEach(() => {
    require('../server').resetHistory();
  });

  test('should add two numbers correctly', async () => {
    const res = await request(app)
      .post('/calculate')
      .send({
        operation: 'add',
        a: 2,
        b: 3
      });
    
    expect(res.status).toBe(200);
    expect(res.body.result).toBe(5);
  });

  test('should subtract two numbers correctly', async () => {
    const res = await request(app)
      .post('/calculate')
      .send({
        operation: 'subtract',
        a: 5,
        b: 3
      });
    
    expect(res.status).toBe(200);
    expect(res.body.result).toBe(2);
  });

  test('should multiply two numbers correctly', async () => {
    const res = await request(app)
      .post('/calculate')
      .send({
        operation: 'multiply',
        a: 4,
        b: 3
      });
    
    expect(res.status).toBe(200);
    expect(res.body.result).toBe(12);
  });

  test('should divide two numbers correctly', async () => {
    const res = await request(app)
      .post('/calculate')
      .send({
        operation: 'divide',
        a: 10,
        b: 2
      });
    
    expect(res.status).toBe(200);
    expect(res.body.result).toBe(5);
  });

  test('should handle invalid numeric input', async () => {
    const res = await request(app)
      .post('/calculate')
      .send({
        operation: 'add',
        a: 'not_a_number',
        b: 5
      });
    
    expect(res.status).toBe(400);
    expect(res.body.error).toBe('a must be a finite number');
  });

  test('should handle missing operands', async () => {
    const res = await request(app)
      .post('/calculate')
      .send({
        operation: 'add',
        b: 5
      });

    expect(res.status).toBe(400);
    expect(res.body.error).toBe('a is required');
  });

  test('should handle malformed JSON', async () => {
    const res = await request(app)
      .post('/calculate')
      .set('Content-Type', 'application/json')
      .send('{"operation":"add","a":2,');

    expect(res.status).toBe(400);
    expect(res.body.error).toBe('Malformed JSON request body');
  });

  test('should handle division by zero', async () => {
    const res = await request(app)
      .post('/calculate')
      .send({
        operation: 'divide',
        a: 10,
        b: 0
      });
    
    expect(res.status).toBe(400);
    expect(res.body.error).toBe('Division by zero');
  });

  test('should handle invalid operation', async () => {
    const res = await request(app)
      .post('/calculate')
      .send({
        operation: 'invalid_operation',
        a: 10,
        b: 5
      });
    
    expect(res.status).toBe(400);
    expect(res.body.error).toBe('Invalid operation');
  });

  test('should maintain history limit of 10 calculations', async () => {
    // Perform 11 calculations to exceed the limit
    for (let i = 0; i < 11; i++) {
      await request(app)
        .post('/calculate')
        .send({
          operation: 'add',
          a: 1,
          b: 1
        });
    }
    
    // Get history and check its length
    const res = await request(app).get('/history');
    expect(res.status).toBe(200);
    expect(res.body.length).toBe(10);
  });
});
