const express = require('express');
const path = require('path');
const app = express();
const port = process.env.PORT || 3000;

// Middleware to parse JSON bodies
app.use(express.json());
app.use(express.static('public'));

// Calculator functions
function add(a, b) {
    return a + b;
}

function subtract(a, b) {
    return a - b;
}

function multiply(a, b) {
    return a * b;
}

function divide(a, b) {
    if (b === 0) {
        throw new Error('Division by zero');
    }
    return a / b;
}

function parseOperand(value, name) {
    const number = Number(value);
    if (!Number.isFinite(number)) {
        throw new Error(`${name} must be a finite number`);
    }
    return number;
}

// History array to store calculations
let history = [];

function resetHistory() {
    history = [];
}

// API endpoints
app.post('/calculate', (req, res) => {
    const { operation, a, b } = req.body;

    try {
        const left = parseOperand(a, 'a');
        const right = parseOperand(b, 'b');
        let result;

        switch(operation) {
            case 'add':
                result = add(left, right);
                break;
            case 'subtract':
                result = subtract(left, right);
                break;
            case 'multiply':
                result = multiply(left, right);
                break;
            case 'divide':
                result = divide(left, right);
                break;
            default:
                return res.status(400).json({ error: 'Invalid operation' });
        }

        const calculation = {
            operation,
            a: left,
            b: right,
            result,
            timestamp: new Date()
        };

        history.push(calculation);

        if (history.length > 10) {
            history.shift();
        }

        res.json({ result });
    } catch (error) {
        res.status(400).json({ error: error.message });
    }
});

app.get('/history', (req, res) => {
    res.json(history);
});

// Serve the main HTML page
app.get('/', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'index.html'));
});

const calculatorHelpers = {
    add,
    subtract,
    multiply,
    divide,
    parseOperand
};

module.exports = { app, calculatorHelpers, resetHistory };

// Only start the server if this file is run directly
if (require.main === module) {
    app.listen(port, () => {
        console.log(`Calculator app listening at http://localhost:${port}`);
    });
}
